// The relay: checks an app request, adds the owner's key, forwards it to the Claude API and passes the answer back.
// The contract is ios/OffloadKit/RELAY_CONTRACT.md. Everything here is plain functions over Request and Response;
// the storage and the network are injected, so the tests run in Node without Cloudflare.

import { cost, sha256hex, type Caps, type LedgerApi, type Usage } from "./ledger.ts";

export interface Env {
  /** Secret: the owner's Anthropic API key. */
  ANTHROPIC_API_KEY: string;
  /** Secret: guards the /admin routes. Without it they do not exist. */
  ADMIN_SECRET?: string;
  /** The API version the relay sends upstream, whatever the app sent. */
  ANTHROPIC_VERSION: string;
  /** Comma separated hashes of the accepted system prompt plus tools (scripts/prompt-hash.ts prints them). */
  PROMPT_HASHES: string;
  DAILY_REQUESTS_PER_TOKEN: string;
  DAILY_USD_PER_TOKEN: string;
  GLOBAL_DAILY_USD: string;
  /** Tests only; the API otherwise. */
  UPSTREAM?: string;
}

export interface Deps {
  env: Env;
  ledger: LedgerApi;
  fetch: (url: string, init: RequestInit) => Promise<Response>;
  now: () => number;
  /** Keeps the Worker alive for work after the response has started (counting spend). */
  waitUntil: (p: Promise<unknown>) => void;
  /** One line per request: counts, the token's short id, status and timing. Nothing else. */
  log: (line: Record<string, string | number>) => void;
}

export const MODELS = ["claude-sonnet-5-5", "claude-haiku-5-5"];
export const MAX_TOKENS = 4000;
/** The app's largest bodies are a few tens of KB (tools and system are about 7,600 tokens; a conversation ends after 16 turns). */
export const MAX_BODY_BYTES = 512 * 1024;
const FIELDS = new Set(["model", "max_tokens", "cache_control", "tools", "tool_choice", "system", "messages", "output_config", "stream"]);
/** The only upstream headers that come back to the app. */
const PASSED_BACK = ["content-type", "retry-after", "request-id"];

/** An error in the API's own shape, so the app reads it with the same code as a direct answer. */
export function apiError(status: number, type: string, message: string, headers: Record<string, string> = {}): Response {
  return Response.json({ type: "error", error: { type, message } }, { status, headers });
}

/** JSON with keys sorted at every level: the same value always gives the same text, whatever bytes the app sent. */
export function canonical(v: unknown): string {
  const sort = (x: unknown): unknown =>
    Array.isArray(x)
      ? x.map(sort)
      : x && typeof x === "object"
        ? Object.fromEntries(Object.keys(x).sort().map((k) => [k, sort((x as Record<string, unknown>)[k])]))
        : x;
  return JSON.stringify(sort(v));
}

/** The prompt version a request carries: a hash of its `system` and `tools`. */
export const promptHash = (system: unknown, tools: unknown) => sha256hex(canonical({ system, tools }));

const WARM_FIELDS = ["max_tokens", "messages", "model", "output_config", "system", "tool_choice", "tools"];

/** `max_tokens: 0` is the app's cache warm-up (`Agent.warmBody`): the API reads the prompt, writes the cache and
 *  answers with no content. Accepted in that one shape only, so it cannot carry anything but the app's own prefix:
 *  the placeholder message, tools on auto, an effort, and neither `stream` nor the top-level `cache_control`.
 *  The model and the prompt hash are checked like any request's. */
function refuseWarm(b: Record<string, unknown>): string | null {
  const shape =
    canonical(Object.keys(b).sort()) === canonical(WARM_FIELDS) &&
    canonical(b.messages) === '[{"content":"warmup","role":"user"}]' &&
    canonical(b.tool_choice) === '{"type":"auto"}' &&
    /^\{"effort":"(low|medium|high)"\}$/.test(canonical(b.output_config));
  return shape ? null : "max_tokens 0 is accepted only as the app's cache warm-up.";
}

/** Why a body is not one the app sends, or null when it is. */
export async function refuseBody(body: unknown, env: Env): Promise<string | null> {
  if (!body || typeof body !== "object" || Array.isArray(body)) return "The body must be a JSON object.";
  const b = body as Record<string, unknown>;
  for (const k of Object.keys(b)) if (!FIELDS.has(k)) return `The field ${k} is not accepted by this relay.`;
  if (typeof b.model !== "string" || !MODELS.includes(b.model)) return "This model is not accepted by this relay.";
  if (b.max_tokens === 0) {
    const refusal = refuseWarm(b);
    if (refusal) return refusal;
  } else if (!Number.isInteger(b.max_tokens) || (b.max_tokens as number) < 1 || (b.max_tokens as number) > MAX_TOKENS) {
    return `max_tokens must be a whole number from 1 to ${MAX_TOKENS}.`;
  }
  if (b.stream !== undefined && typeof b.stream !== "boolean") return "stream must be true or false.";
  if (!Array.isArray(b.messages)) return "messages must be a list.";
  const allowed = env.PROMPT_HASHES.split(",").map((s) => s.trim()).filter(Boolean);
  if (!allowed.includes(await promptHash(b.system, b.tools))) return "This prompt version is not accepted by this relay.";
  return null;
}

/** Copies the usage numbers of a `message_start` or `message_delta` event line into `usage`. The delta's counts are
 *  cumulative (platform.claude.com streaming docs, read 2026-12-09), so a later value replaces an earlier one. */
export function readUsageLine(line: string, usage: Usage): void {
  if (!line.startsWith("data:") || !(line.includes('"message_start"') || line.includes('"message_delta"'))) return;
  let e: { type?: string; message?: { usage?: Usage }; usage?: Usage };
  try {
    e = JSON.parse(line.slice(5));
  } catch {
    return;
  }
  const u = e.type === "message_start" ? e.message?.usage : e.type === "message_delta" ? e.usage : undefined;
  if (u) copyUsage(u, usage);
}

function copyUsage(from: Usage, to: Usage) {
  for (const k of ["input_tokens", "output_tokens", "cache_creation_input_tokens", "cache_read_input_tokens"] as const) {
    if (typeof from[k] === "number") to[k] = from[k];
  }
}

/** Passes a stream through chunk by chunk as it arrives, reading usage on the side. `done` runs once, when the stream
 *  ends, breaks or is cancelled by the app; a break is passed on as a break (no `message_stop` is invented). */
export function tap(body: ReadableStream<Uint8Array>, done: (u: Usage) => void): ReadableStream<Uint8Array> {
  const reader = body.getReader();
  const decoder = new TextDecoder();
  const usage: Usage = {};
  let rest = "";
  let ended = false;
  const end = () => {
    if (!ended) {
      ended = true;
      done(usage);
    }
  };
  return new ReadableStream<Uint8Array>(
    {
      async pull(c) {
        let r: ReadableStreamReadResult<Uint8Array>;
        try {
          r = await reader.read();
        } catch (e) {
          end();
          c.error(e);
          return;
        }
        if (r.done) {
          end();
          c.close();
          return;
        }
        c.enqueue(r.value);
        rest += decoder.decode(r.value, { stream: true });
        const lines = rest.split("\n");
        rest = lines.pop() ?? "";
        for (const line of lines) readUsageLine(line.trimEnd(), usage);
      },
      cancel(reason) {
        end();
        return reader.cancel(reason);
      },
    },
    { highWaterMark: 0 },
  );
}

const caps = (env: Env): Caps => ({
  requestsPerToken: Number(env.DAILY_REQUESTS_PER_TOKEN),
  usdPerToken: Number(env.DAILY_USD_PER_TOKEN),
  globalUsd: Number(env.GLOBAL_DAILY_USD),
});

export async function handle(request: Request, deps: Deps): Promise<Response> {
  try {
    const { pathname } = new URL(request.url);
    if (pathname.startsWith("/admin/")) return await admin(request, pathname, deps);
    if (request.method === "POST" && pathname === "/v1/messages") return await messages(request, deps);
    if (request.method === "GET" && /^\/v1\/models\/[^/]+$/.test(pathname)) {
      // The app's "Sına" check: answered here, costs no tokens.
      const token = request.headers.get("offload-install-token");
      if (token && (await deps.ledger.valid(await sha256hex(token)))) return Response.json({});
      return apiError(401, "authentication_error", "Unknown or revoked install token.");
    }
    return apiError(404, "not_found_error", "Not found.");
  } catch {
    return apiError(500, "api_error", "The relay failed.");
  }
}

async function messages(request: Request, deps: Deps): Promise<Response> {
  const { env } = deps;
  const t0 = deps.now();
  const token = request.headers.get("offload-install-token");
  if (!token) return apiError(401, "authentication_error", "Missing install token.");
  const tokenHash = await sha256hex(token);

  const declared = Number(request.headers.get("content-length") ?? 0);
  if (declared > MAX_BODY_BYTES) return apiError(413, "request_too_large", "The request is too large.");
  const bytes = await request.arrayBuffer();
  if (bytes.byteLength > MAX_BODY_BYTES) return apiError(413, "request_too_large", "The request is too large.");
  let body: Record<string, unknown>;
  try {
    body = JSON.parse(new TextDecoder().decode(bytes));
  } catch {
    return apiError(400, "invalid_request_error", "The body is not JSON.");
  }
  const refusal = await refuseBody(body, env);
  if (refusal) return apiError(400, "invalid_request_error", refusal);

  const a = await deps.ledger.admit(tokenHash, caps(env), t0);
  if (!a.ok) {
    if (a.status === 401) return apiError(401, "authentication_error", "Unknown or revoked install token.");
    if (a.status === 402) return apiError(402, "billing_error", "The relay's daily spend limit is reached.");
    return apiError(429, "rate_limit_error", "This install's daily limit is reached.", { "retry-after": String(a.retryAfter) });
  }

  const model = body.model as string;
  /** Logs the request and returns the spend update, which the Worker waits for after the answer is sent. */
  const finish = (status: number, usage: Usage) => {
    deps.log({
      token: a.id,
      status,
      ms: deps.now() - t0,
      input: usage.input_tokens ?? 0,
      output: usage.output_tokens ?? 0,
      cache_write: usage.cache_creation_input_tokens ?? 0,
      cache_read: usage.cache_read_input_tokens ?? 0,
    });
    return deps.ledger.spend(a.day, a.id, cost(model, usage));
  };

  let upstream: Response;
  try {
    // Built from nothing: no header the app sent is forwarded. The body goes on as the exact bytes the app sent.
    upstream = await deps.fetch(`${env.UPSTREAM ?? "https://api.anthropic.com"}/v1/messages`, {
      method: "POST",
      headers: { "x-api-key": env.ANTHROPIC_API_KEY, "anthropic-version": env.ANTHROPIC_VERSION, "content-type": "application/json" },
      body: bytes,
    });
  } catch {
    deps.waitUntil(finish(502, {}));
    return apiError(502, "api_error", "The Claude API could not be reached.");
  }

  if (upstream.status === 401 || upstream.status === 403) {
    // The owner's key was refused, not the tester's token: the app must not show "key not accepted".
    await upstream.body?.cancel();
    deps.waitUntil(finish(upstream.status, {}));
    return apiError(502, "api_error", "The relay could not use its Claude API key.");
  }

  const headers = new Headers();
  for (const h of PASSED_BACK) {
    const v = upstream.headers.get(h);
    if (v !== null) headers.set(h, v);
  }
  const streamed = upstream.ok && upstream.body && (upstream.headers.get("content-type") ?? "").includes("text/event-stream");
  if (streamed) {
    // Registered before the answer starts, settled when the stream ends: the count never holds up a chunk.
    let counted!: (p: Promise<void>) => void;
    deps.waitUntil(new Promise<void>((r) => (counted = r)));
    return new Response(tap(upstream.body!, (u) => counted(finish(upstream.status, u))), { status: upstream.status, headers });
  }
  const answer = await upstream.arrayBuffer();
  const usage: Usage = {};
  if (upstream.ok) {
    try {
      copyUsage(JSON.parse(new TextDecoder().decode(answer)).usage ?? {}, usage);
    } catch {
      // Not JSON: passed back as it is, nothing counted.
    }
  }
  deps.waitUntil(finish(upstream.status, usage));
  return new Response(answer, { status: upstream.status, headers });
}

async function admin(request: Request, pathname: string, deps: Deps): Promise<Response> {
  const secret = deps.env.ADMIN_SECRET;
  if (!secret) return apiError(404, "not_found_error", "Not found.");
  const given = (request.headers.get("authorization") ?? "").replace(/^Bearer /, "");
  // Compared as hashes, so the comparison's timing says nothing about the secret.
  if ((await sha256hex(given)) !== (await sha256hex(secret))) return apiError(401, "authentication_error", "Wrong admin secret.");
  const { ledger } = deps;
  const now = deps.now();
  const route = `${request.method} ${pathname}`;
  if (route === "POST /admin/tokens") {
    // An optional label the owner chooses to tell tokens apart ("1", "Ayşe"); the relay needs no name.
    const { label } = ((await request.json().catch(() => ({}))) ?? {}) as { label?: unknown };
    if (label !== undefined && label !== null && typeof label !== "string" && typeof label !== "number") {
      return apiError(400, "invalid_request_error", 'Send {} or {"label": "..."}.');
    }
    const text = label === undefined || label === null ? "" : String(label).trim();
    return Response.json(await ledger.issue(text || undefined, now));
  }
  if (route === "GET /admin/tokens") return Response.json(await ledger.tokens());
  const revoke = /^POST \/admin\/tokens\/([0-9a-f]{12})\/revoke$/.exec(route);
  if (revoke) {
    return (await ledger.revoke(revoke[1], now)) ? Response.json({ revoked: revoke[1] }) : apiError(404, "not_found_error", "No such token.");
  }
  if (route === "GET /admin/today") return Response.json(await ledger.today(now));
  if (route === "POST /admin/stop") return Response.json({ stopped: await ledger.setStopped(true) });
  if (route === "POST /admin/start") return Response.json({ stopped: await ledger.setStopped(false) });
  return apiError(404, "not_found_error", "Not found.");
}
