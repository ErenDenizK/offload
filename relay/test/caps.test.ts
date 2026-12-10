// (2) Per-token daily caps on requests and estimated spend, the global dollar breaker, the Istanbul day.
import assert from "node:assert/strict";
import { test } from "node:test";
import { cost, istanbulDay, secondsToNextDay } from "../src/ledger.ts";
import { NOON, appBody, message, post, setup, warmBody } from "./helpers.ts";

const errorType = async (res: Response) => ((await res.json()) as { error: { type: string } }).error.type;

test("the request cap answers 429 rate_limit_error with retry-after until Istanbul midnight", async () => {
  const r = await setup({ env: { DAILY_REQUESTS_PER_TOKEN: "2" } });
  const token = await r.issue();
  for (let i = 0; i < 2; i++) assert.equal((await r.send("/v1/messages", post(token, appBody()))).status, 200);
  const res = await r.send("/v1/messages", post(token, appBody()));
  assert.equal(res.status, 429);
  assert.equal(res.headers.get("retry-after"), String(12 * 3600)); // 12:00 to 24:00 Istanbul
  assert.equal(await errorType(res), "rate_limit_error");
  assert.equal(r.calls.length, 2);
  // Another tester is not affected.
  assert.equal((await r.send("/v1/messages", post(await r.issue("B"), appBody()))).status, 200);
});

test("the spend cap counts dollars from each answer's usage", async () => {
  // 100,000 output tokens on Sonnet 5.5 cost $1.00, this test's per-token cap.
  const r = await setup({ upstream: async () => message({ input_tokens: 0, output_tokens: 100_000 }) });
  const token = await r.issue();
  assert.equal((await r.send("/v1/messages", post(token, appBody()))).status, 200);
  await r.settle();
  assert.equal((await r.today()).perToken[0].usd, 1);
  const res = await r.send("/v1/messages", post(token, appBody()));
  assert.equal(res.status, 429);
  assert.ok(Number(res.headers.get("retry-after")) > 0);
});

test("the global breaker answers 402 billing_error to everyone", async () => {
  const r = await setup({
    env: { GLOBAL_DAILY_USD: "0.5", DAILY_USD_PER_TOKEN: "10" },
    upstream: async () => message({ output_tokens: 50_000 }), // $0.50
  });
  const a = await r.issue("A");
  assert.equal((await r.send("/v1/messages", post(a, appBody()))).status, 200);
  await r.settle();
  for (const t of [a, await r.issue("B")]) {
    const res = await r.send("/v1/messages", post(t, appBody()));
    assert.equal(res.status, 402);
    assert.equal(await errorType(res), "billing_error");
  }
  assert.equal(r.calls.length, 1);
});

test("counters start again at midnight in Istanbul (21:00 UTC), not at UTC midnight", async () => {
  const r = await setup({ env: { DAILY_REQUESTS_PER_TOKEN: "1" } });
  const token = await r.issue();
  const lastSecond = Date.UTC(2026, 11, 9, 20, 59, 59); // 23:59:59 Istanbul
  r.setNow(lastSecond);
  assert.equal((await r.send("/v1/messages", post(token, appBody()))).status, 200);
  const res = await r.send("/v1/messages", post(token, appBody()));
  assert.equal(res.status, 429);
  assert.equal(res.headers.get("retry-after"), "1");
  r.setNow(Date.UTC(2026, 11, 9, 21, 0, 0)); // 00:00 Istanbul, 10 December
  assert.equal((await r.send("/v1/messages", post(token, appBody()))).status, 200);
  assert.equal((await r.today()).day, "2026-12-10");
});

test("a cache warm-up counts against the request cap and is refused past it like any request", async () => {
  const r = await setup({ env: { DAILY_REQUESTS_PER_TOKEN: "2" } });
  const token = await r.issue();
  assert.equal((await r.send("/v1/messages", post(token, warmBody()))).status, 200);
  assert.equal((await r.send("/v1/messages", post(token, appBody()))).status, 200);
  assert.equal((await r.send("/v1/messages", post(token, warmBody()))).status, 429);
  assert.equal((await r.send("/v1/messages", post(token, appBody()))).status, 429);
  assert.equal(r.calls.length, 2);
});

test("day and price arithmetic", () => {
  assert.equal(istanbulDay(NOON), "2026-12-09");
  assert.equal(istanbulDay(Date.UTC(2026, 11, 8, 21, 0, 0)), "2026-12-09");
  assert.equal(istanbulDay(Date.UTC(2026, 11, 8, 20, 59, 59)), "2026-12-08");
  assert.equal(secondsToNextDay(Date.UTC(2026, 11, 8, 21, 0, 0)), 86_400);
  // The study's check: the Sonnet scorecard's tokens cost $1.094 at these prices; one cached request here:
  const usd = cost("claude-sonnet-5-5", {
    input_tokens: 1_000_000,
    output_tokens: 1_000_000,
    cache_creation_input_tokens: 1_000_000,
    cache_read_input_tokens: 1_000_000,
  });
  assert.equal(usd, 2 + 10 + 2.5 + 0.1);
  assert.equal(cost("claude-haiku-5-5", { input_tokens: 1_000_000, output_tokens: 1_000_000 }), 0.6);
});
