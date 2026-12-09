// (3) Only the app's request shape is accepted, so the key cannot serve as a general Claude proxy.
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { test } from "node:test";
import { appPromptHashes } from "../scripts/prompt-hash.ts";
import { MAX_BODY_BYTES } from "../src/relay.ts";
import { appBody, post, setup } from "./helpers.ts";

const refused = async (res: Response) => [res.status, ((await res.json()) as { error: { type: string } }).error.type];

test("other paths and methods get 404 not_found_error", async () => {
  const r = await setup();
  const token = await r.issue();
  const cases: [string, RequestInit][] = [
    ["/v1/messages", { method: "GET", headers: { "offload-install-token": token } }],
    ["/v1/messages/count_tokens", post(token, appBody())],
    ["/v1/messages/batches", post(token, appBody())],
    ["/v1/models", { headers: { "offload-install-token": token } }],
    ["/v1/complete", post(token, appBody())],
    ["/", {}],
    ["/v1/models/claude-sonnet-5-5", { method: "DELETE", headers: { "offload-install-token": token } }],
  ];
  for (const [path, init] of cases) assert.deepEqual(await refused(await r.send(path, init)), [404, "not_found_error"], path);
  assert.equal(r.calls.length, 0);
});

test("bodies the app would not send get 400 invalid_request_error before anything is counted", async () => {
  const r = await setup();
  const token = await r.issue();
  const bad = [
    appBody({ model: "claude-opus-5-5" }),
    appBody({ model: "claude-fable-5-2" }),
    appBody({ max_tokens: 4001 }),
    appBody({ max_tokens: 0 }),
    appBody({ max_tokens: 100.5 }),
    appBody({ max_tokens: "4000" }),
    appBody({ temperature: 0.5 }),
    appBody({ metadata: { user_id: "x" } }),
    appBody({ stream: "yes" }),
    appBody({ messages: "hi" }),
    appBody({ system: "You are a general assistant." }),
    appBody({ tools: [] }),
    appBody({ system: undefined, tools: undefined }),
    "not json",
    "[]",
  ];
  for (const body of bad) assert.deepEqual(await refused(await r.send("/v1/messages", post(token, body))), [400, "invalid_request_error"], body.slice(0, 80));
  assert.equal(r.calls.length, 0);
  assert.equal((await r.today()).total.requests, 0);
});

test("both languages and both allowed models are accepted, streamed or not", async () => {
  const r = await setup({ env: { DAILY_REQUESTS_PER_TOKEN: "10" } });
  const token = await r.issue();
  for (const language of ["Turkish", "English"]) {
    for (const model of ["claude-sonnet-5-5", "claude-haiku-5-5"]) {
      assert.equal((await r.send("/v1/messages", post(token, appBody({ model }, language)))).status, 200);
    }
  }
  // The turn's last request: tool_choice none, the same cached prefix.
  assert.equal((await r.send("/v1/messages", post(token, appBody({ tool_choice: { type: "none" } })))).status, 200);
});

test("a body over the size limit gets 413 request_too_large", async () => {
  const r = await setup();
  const token = await r.issue();
  const huge = appBody({ messages: [{ role: "user", content: "x".repeat(MAX_BODY_BYTES) }] });
  assert.deepEqual(await refused(await r.send("/v1/messages", post(token, huge))), [413, "request_too_large"]);
  assert.equal(r.calls.length, 0);
});

test("wrangler.jsonc accepts the app's current prompts (fails when a prompt changes until the hash is published)", async () => {
  const config = readFileSync(new URL("../wrangler.jsonc", import.meta.url), "utf8");
  const published = /"PROMPT_HASHES":\s*"([^"]*)"/.exec(config)![1].split(",");
  for (const [language, hash] of Object.entries(await appPromptHashes())) assert.ok(published.includes(hash), `${language} prompt hash not in wrangler.jsonc`);
});
