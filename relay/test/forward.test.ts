// (4) The key and version are added by the relay; nothing the app sent is forwarded but the body's bytes.
// (5) Streaming passes through unbuffered; usage is counted when the stream ends. Non-streamed answers too.
// (6) Logs carry counts, the token's short id, status and timing; nothing of the bodies is kept.
// (7) Upstream errors reach the app as the contract maps them.
import assert from "node:assert/strict";
import { test } from "node:test";
import { KEY, appBody, feed, message, post, setup, sse } from "./helpers.ts";

test("the upstream request carries the owner's key, the pinned version and the app's exact bytes, nothing else", async () => {
  const r = await setup({ env: { UPSTREAM: "https://upstream.test" } });
  const token = await r.issue();
  const body = appBody();
  await r.send(
    "/v1/messages",
    post(token, body, {
      "anthropic-version": "2023-06-01",
      "anthropic-beta": "some-beta",
      "x-api-key": "sk-ant-someone-elses",
      authorization: "Bearer x",
      cookie: "a=b",
      "x-forwarded-for": "1.2.3.4",
    }),
  );
  assert.equal(r.calls.length, 1);
  const { url, init } = r.calls[0];
  assert.equal(url, "https://upstream.test/v1/messages");
  assert.equal(init.method, "POST");
  assert.deepEqual(init.headers, { "x-api-key": KEY, "anthropic-version": "2026-10-21", "content-type": "application/json" });
  assert.equal(new TextDecoder().decode(init.body as ArrayBuffer), body);
});

test("a non-streamed answer comes back byte for byte, with only safe headers, and its usage is counted", async () => {
  const usage = { input_tokens: 1000, output_tokens: 2000, cache_creation_input_tokens: 4000, cache_read_input_tokens: 8000 };
  const expected = await message(usage).text();
  const r = await setup({ upstream: async () => message(usage) });
  const token = await r.issue();
  const res = await r.send("/v1/messages", post(token, appBody()));
  assert.equal(res.status, 200);
  assert.equal(await res.text(), expected);
  assert.equal(res.headers.get("request-id"), "req_1");
  assert.equal(res.headers.get("anthropic-ratelimit-requests-remaining"), null);
  await r.settle();
  // 1000*2 + 2000*10 + 4000*2.5 + 8000*0.1 per million
  assert.equal((await r.today()).total.usd, (2000 + 20000 + 10000 + 800) / 1e6);
});

test("a stream is passed through chunk by chunk, before upstream has finished, and counted at its end", async () => {
  const up = feed();
  const r = await setup({ upstream: async () => up.response() });
  const token = await r.issue();
  const start = sse("message_start", {
    type: "message_start",
    message: { id: "m", usage: { input_tokens: 100, cache_read_input_tokens: 7000, output_tokens: 1 } },
  });
  up.push(start);
  const res = await r.send("/v1/messages", post(token, appBody({ stream: true })));
  assert.equal(res.status, 200);
  assert.match(res.headers.get("content-type")!, /text\/event-stream/);
  const reader = res.body!.getReader();
  const decoder = new TextDecoder();
  // The first event reaches the app while upstream is still open.
  assert.equal(decoder.decode((await reader.read()).value), start);
  const tool = sse("content_block_start", { type: "content_block_start", index: 0, content_block: { type: "tool_use", name: "add" } });
  up.push(tool);
  assert.equal(decoder.decode((await reader.read()).value), tool);
  assert.equal((await r.today()).total.usd, 0, "counted before the end");
  // An event split across two chunks is still read.
  const delta = sse("message_delta", { type: "message_delta", delta: { stop_reason: "end_turn" }, usage: { output_tokens: 300 } });
  up.push(delta.slice(0, 30));
  up.push(delta.slice(30) + sse("message_stop", { type: "message_stop" }));
  up.close();
  let rest = "";
  for (let c = await reader.read(); !c.done; c = await reader.read()) rest += decoder.decode(c.value);
  assert.equal(rest, delta + sse("message_stop", { type: "message_stop" }));
  await r.settle();
  assert.equal((await r.today()).total.usd, (100 * 2 + 7000 * 0.1 + 300 * 10) / 1e6);
  assert.equal(r.logs.at(-1)!.output, 300);
});

test("an error event mid-stream passes through unchanged", async () => {
  const up = feed();
  const r = await setup({ upstream: async () => up.response() });
  const token = await r.issue();
  const events = sse("message_start", { type: "message_start", message: { usage: { input_tokens: 5 } } }) +
    sse("error", { type: "error", error: { type: "overloaded_error", message: "Overloaded" } });
  up.push(events);
  up.close();
  const res = await r.send("/v1/messages", post(token, appBody({ stream: true })));
  assert.equal(await res.text(), events);
});

test("when upstream drops mid-stream the app's stream breaks too, with no invented message_stop, and input is counted", async () => {
  const up = feed();
  const r = await setup({ upstream: async () => up.response() });
  const token = await r.issue();
  up.push(sse("message_start", { type: "message_start", message: { usage: { input_tokens: 1000 } } }));
  const res = await r.send("/v1/messages", post(token, appBody({ stream: true })));
  const reader = res.body!.getReader();
  await reader.read();
  up.fail();
  await assert.rejects(reader.read());
  await r.settle();
  assert.equal((await r.today()).total.usd, (1000 * 2) / 1e6);
});

test("upstream errors pass through with their status, type and retry-after", async () => {
  const cases: [number, string, Record<string, string>][] = [
    [529, "overloaded_error", {}],
    [429, "rate_limit_error", { "retry-after": "30" }],
    [500, "api_error", {}],
    [504, "timeout_error", {}],
    [400, "invalid_request_error", {}],
  ];
  for (const [status, type, headers] of cases) {
    const r = await setup({ upstream: async () => Response.json({ type: "error", error: { type, message: "m" } }, { status, headers }) });
    const res = await r.send("/v1/messages", post(await r.issue(), appBody({ stream: true })));
    assert.equal(res.status, status);
    assert.equal(((await res.json()) as { error: { type: string } }).error.type, type);
    assert.equal(res.headers.get("retry-after"), headers["retry-after"] ?? null);
    await r.settle();
    assert.equal((await r.today()).total.usd, 0);
  }
});

test("an upstream 401 or 403 (the owner's key refused) reaches the app as 502 api_error, never as a refused key", async () => {
  for (const [status, type] of [[401, "authentication_error"], [403, "permission_error"]] as const) {
    for (const stream of [false, true]) {
      const r = await setup({ upstream: async () => Response.json({ type: "error", error: { type, message: "invalid x-api-key" } }, { status }) });
      const res = await r.send("/v1/messages", post(await r.issue(), appBody({ stream })));
      assert.equal(res.status, 502, `${status} stream ${stream}`);
      const text = await res.text();
      assert.equal((JSON.parse(text) as { error: { type: string } }).error.type, "api_error");
      assert.ok(!text.includes("x-api-key"), "the upstream message is not passed on");
      await r.settle();
      assert.equal(r.logs.at(-1)!.status, status, "the owner sees the real status in the log");
      assert.equal((await r.today()).total.usd, 0);
    }
  }
});

test("an unreachable upstream is 502 api_error", async () => {
  const r = await setup({
    upstream: async () => {
      throw new TypeError("network");
    },
  });
  const res = await r.send("/v1/messages", post(await r.issue(), appBody()));
  assert.equal(res.status, 502);
  assert.equal(((await res.json()) as { error: { type: string } }).error.type, "api_error");
});

test("logs and storage hold counts only: no words, no key, no token", async () => {
  const r = await setup({ upstream: async () => message({ input_tokens: 3, output_tokens: 4 }) });
  const token = await r.issue();
  await r.send("/v1/messages", post(token, appBody()));
  await r.settle();
  assert.equal(r.logs.length, 1);
  assert.deepEqual(Object.keys(r.logs[0]).sort(), ["cache_read", "cache_write", "input", "ms", "output", "status", "token"]);
  const kept = JSON.stringify(r.logs) + JSON.stringify([...r.store.map]);
  for (const secret of ["süt", "Tamam", KEY, token, "LANGUAGE"]) assert.ok(!kept.includes(secret), secret);
});
