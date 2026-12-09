// The Worker's glue: the entry point reaches the ledger through the Durable Object's fetch, as on Cloudflare.
import assert from "node:assert/strict";
import { test } from "node:test";
import worker, { LedgerObject } from "../src/index.ts";
import { ADMIN, KEY, MemoryStore, appBody, message, post } from "./helpers.ts";
import { appPromptHashes } from "../scripts/prompt-hash.ts";

test("the Worker entry issues a token, admits a request and counts it through the Durable Object", async () => {
  const object = new LedgerObject({ storage: new MemoryStore() });
  const env = {
    ANTHROPIC_API_KEY: KEY,
    ADMIN_SECRET: ADMIN,
    ANTHROPIC_VERSION: "2026-10-21",
    PROMPT_HASHES: Object.values(await appPromptHashes()).join(","),
    DAILY_REQUESTS_PER_TOKEN: "5",
    DAILY_USD_PER_TOKEN: "1",
    GLOBAL_DAILY_USD: "5",
    UPSTREAM: "https://upstream.test",
    LEDGER: {
      idFromName: (name: string) => name,
      get: () => ({ fetch: (url: string, init: RequestInit) => object.fetch(new Request(url, init)) }),
    },
  };
  const pending: Promise<unknown>[] = [];
  const ctx = { waitUntil: (p: Promise<unknown>) => void pending.push(p) };
  const realFetch = globalThis.fetch;
  globalThis.fetch = async () => message({ output_tokens: 1000 });
  try {
    const issued = await worker.fetch(
      new Request("https://relay.test/admin/tokens", { method: "POST", headers: { authorization: `Bearer ${ADMIN}` }, body: '{"label":"E"}' }),
      env,
      ctx,
    );
    const { token } = (await issued.json()) as { token: string };
    const res = await worker.fetch(new Request("https://relay.test/v1/messages", post(token, appBody())), env, ctx);
    assert.equal(res.status, 200);
    await Promise.all(pending);
    const today = (await object.ledger.today(Date.now())) as { total: { requests: number; usd: number } };
    assert.deepEqual(today.total, { requests: 1, usd: 0.01 });
    // An operation the ledger does not have is refused.
    const bad = await object.fetch(new Request("https://ledger/", { method: "POST", body: '{"op":"constructor","args":[]}' }));
    assert.equal(bad.status, 400);
  } finally {
    globalThis.fetch = realFetch;
  }
});
