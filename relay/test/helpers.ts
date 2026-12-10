import { Ledger, type Store } from "../src/ledger.ts";
import { canonical, handle, type Deps, type Env } from "../src/relay.ts";
import { appPrompt, appPromptHashes } from "../scripts/prompt-hash.ts";

/** A Durable Object's storage, in memory. Values are copied in and out, as real storage does. */
export class MemoryStore implements Store {
  map = new Map<string, unknown>();
  async get<T>(key: string) {
    return structuredClone(this.map.get(key)) as T | undefined;
  }
  async put(key: string, value: unknown) {
    this.map.set(key, structuredClone(value));
  }
  async list<T>({ prefix }: { prefix: string }) {
    const out = new Map<string, T>();
    for (const k of [...this.map.keys()].sort()) if (k.startsWith(prefix)) out.set(k, structuredClone(this.map.get(k)) as T);
    return out;
  }
}

/** 12:00 on 2026-12-09 in Istanbul. */
export const NOON = Date.UTC(2026, 11, 9, 9, 0, 0);
export const KEY = "sk-ant-placeholder-not-a-real-key";
export const ADMIN = "admin-placeholder";

export type Upstream = (url: string, init: RequestInit) => Promise<Response>;

export const message = (usage: Record<string, number>) =>
  Response.json(
    { id: "msg_1", type: "message", role: "assistant", content: [{ type: "text", text: "Tamam." }], stop_reason: "end_turn", usage },
    { headers: { "request-id": "req_1", "anthropic-ratelimit-requests-remaining": "49" } },
  );

export async function setup(opts: { upstream?: Upstream; env?: Partial<Env> } = {}) {
  const store = new MemoryStore();
  const ledger = new Ledger(store);
  const env: Env = {
    ANTHROPIC_API_KEY: KEY,
    ADMIN_SECRET: ADMIN,
    ANTHROPIC_VERSION: "2026-10-21",
    PROMPT_HASHES: Object.values(await appPromptHashes()).join(","),
    DAILY_REQUESTS_PER_TOKEN: "3",
    DAILY_USD_PER_TOKEN: "1",
    GLOBAL_DAILY_USD: "5",
    ...opts.env,
  };
  const calls: { url: string; init: RequestInit }[] = [];
  const logs: Record<string, string | number>[] = [];
  const pending: Promise<unknown>[] = [];
  let now = NOON;
  const deps: Deps = {
    env,
    ledger,
    fetch: async (url, init) => {
      calls.push({ url, init });
      return (opts.upstream ?? (async () => message({ input_tokens: 10, output_tokens: 5 })))(url, init);
    },
    now: () => now,
    waitUntil: (p) => void pending.push(p),
    log: (line) => void logs.push(line),
  };
  return {
    store,
    ledger,
    env,
    calls,
    logs,
    setNow: (t: number) => void (now = t),
    send: (path: string, init: RequestInit = {}) => handle(new Request("https://relay.test" + path, init), deps),
    /** Waits for the work done after an answer (the spend count). */
    settle: () => Promise.all(pending),
    issue: async (label?: string) => (await ledger.issue(label, now)).token,
    today: () => ledger.today(now),
  };
}

/** A request body as the app builds it (Agent.messageBody), encoded with sorted keys as the app does; reminders,
 *  memory and relations off unless asked, as the app's default. */
export function appBody(extra: Record<string, unknown> = {}, language = "Turkish", reminders = false, memory = false, relations = false): string {
  const p = appPrompt(language, reminders, memory, relations);
  return canonical({
    model: "claude-sonnet-5-5",
    max_tokens: 4000,
    cache_control: { type: "ephemeral" },
    tools: p.tools,
    tool_choice: { type: "auto" },
    system: p.system,
    messages: [{ role: "user", content: [{ type: "text", text: "now: 2026-12-09 12:00\nyarın süt al" }] }],
    output_config: { effort: "medium" },
    ...extra,
  });
}

/** The cache warm-up as the app builds it (Agent.warmBody): the same model, tools, system and effort, `max_tokens` 0,
 *  the placeholder message, and neither the top-level `cache_control` nor `stream`. */
export function warmBody(extra: Record<string, unknown> = {}, language = "Turkish", reminders = false, memory = false): string {
  const p = appPrompt(language, reminders, memory);
  return canonical({
    model: "claude-haiku-5-5",
    max_tokens: 0,
    tools: p.tools,
    tool_choice: { type: "auto" },
    system: p.system,
    messages: [{ role: "user", content: "warmup" }],
    output_config: { effort: "medium" },
    ...extra,
  });
}

/** The app's request: its three headers, plus any extra ones a test adds. */
export const post = (token: string | null, body: string, headers: Record<string, string> = {}): RequestInit => ({
  method: "POST",
  headers: {
    ...(token === null ? {} : { "offload-install-token": token }),
    "anthropic-version": "2026-10-21",
    "content-type": "application/json",
    ...headers,
  },
  body,
});

/** An upstream event stream the test feeds by hand. */
export function feed() {
  let c!: ReadableStreamDefaultController<Uint8Array>;
  const stream = new ReadableStream<Uint8Array>({ start: (ctrl) => void (c = ctrl) });
  return {
    response: () => new Response(stream, { headers: { "content-type": "text/event-stream; charset=utf-8", "request-id": "req_2" } }),
    push: (s: string) => c.enqueue(new TextEncoder().encode(s)),
    close: () => c.close(),
    fail: () => c.error(new Error("upstream dropped")),
  };
}

export const sse = (event: string, data: unknown) => `event: ${event}\ndata: ${JSON.stringify(data)}\n\n`;
