// The Cloudflare Worker: wires the handler to the real network and to one Durable Object that keeps the ledger.
// Interfaces used from memory (developers.cloudflare.com was not reachable when this was written, 2026-12-09):
// the module Worker `fetch(request, env, ctx)`, `ctx.waitUntil`, a Durable Object class with a `fetch` method and
// `state.storage.get/put/list`, `env.LEDGER.idFromName(...)` and `.get(id).fetch(...)`. See README "Unverified".

import { Ledger, LEDGER_OPS, type LedgerApi, type Store } from "./ledger.ts";
import { handle, type Env } from "./relay.ts";

interface DurableObjectStub {
  fetch(url: string, init: RequestInit): Promise<Response>;
}
interface DurableObjectNamespace {
  idFromName(name: string): unknown;
  get(id: unknown): DurableObjectStub;
}
interface WorkerEnv extends Env {
  LEDGER: DurableObjectNamespace;
}
interface ExecutionContext {
  waitUntil(p: Promise<unknown>): void;
}

/** The one Durable Object: every token check and count goes through it, one at a time. */
export class LedgerObject {
  ledger: Ledger;

  constructor(state: { storage: Store }) {
    this.ledger = new Ledger(state.storage);
  }

  async fetch(request: Request): Promise<Response> {
    const { op, args } = (await request.json()) as { op: (typeof LEDGER_OPS)[number]; args: unknown[] };
    if (!LEDGER_OPS.includes(op)) return new Response(null, { status: 400 });
    const result = await (this.ledger[op] as (...a: unknown[]) => Promise<unknown>)(...args);
    return Response.json(result ?? null);
  }
}

function ledgerClient(env: WorkerEnv): LedgerApi {
  const stub = env.LEDGER.get(env.LEDGER.idFromName("ledger"));
  const call = async (op: string, args: unknown[]) => {
    const r = await stub.fetch("https://ledger/", { method: "POST", body: JSON.stringify({ op, args }) });
    if (!r.ok) throw new Error(`ledger ${op}: ${r.status}`);
    return r.json();
  };
  return Object.fromEntries(LEDGER_OPS.map((op) => [op, (...args: unknown[]) => call(op, args)])) as unknown as LedgerApi;
}

export default {
  fetch(request: Request, env: WorkerEnv, ctx: ExecutionContext): Promise<Response> {
    return handle(request, {
      env,
      ledger: ledgerClient(env),
      fetch: (url, init) => fetch(url, init),
      now: () => Date.now(),
      waitUntil: (p) => ctx.waitUntil(p),
      log: (line) => console.log(JSON.stringify(line)),
    });
  },
};
