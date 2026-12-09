// The relay's only state: install tokens (as hashes) and each day's counts. Never a request or a response body.

/** The part of a Durable Object's storage the ledger uses (an in-memory map in the tests). */
export interface Store {
  get<T>(key: string): Promise<T | undefined>;
  put(key: string, value: unknown): Promise<void>;
  list<T>(options: { prefix: string }): Promise<Map<string, T>>;
}

export interface Caps {
  requestsPerToken: number;
  usdPerToken: number;
  globalUsd: number;
}

export interface Usage {
  input_tokens?: number;
  output_tokens?: number;
  cache_creation_input_tokens?: number;
  cache_read_input_tokens?: number;
}

/** USD per million tokens, from platform.claude.com/docs/en/about-claude/pricing as read on 2026-12-09
 *  (docs/research/key_cost_speed_2026-12-09.md section 0). Cache writes are the 5 minute price, which is all the app uses.
 *  Haiku's price for prompts over 100,000 tokens is higher; the app's prompts are far below that. */
export const PRICES: Record<string, { input: number; output: number; cacheWrite: number; cacheRead: number }> = {
  "claude-sonnet-5-5": { input: 2.0, output: 10.0, cacheWrite: 2.5, cacheRead: 0.1 },
  "claude-haiku-5-5": { input: 0.1, output: 0.5, cacheWrite: 0.125, cacheRead: 0.01 },
};

/** An estimate of what one answer cost, in USD. */
export function cost(model: string, u: Usage): number {
  const p = PRICES[model];
  if (!p) return 0;
  const n = (x?: number) => (typeof x === "number" && Number.isFinite(x) ? x : 0);
  return (
    (n(u.input_tokens) * p.input +
      n(u.output_tokens) * p.output +
      n(u.cache_creation_input_tokens) * p.cacheWrite +
      n(u.cache_read_input_tokens) * p.cacheRead) /
    1_000_000
  );
}

// Turkey has kept UTC+3 all year since 2016 (no daylight saving), so the Istanbul day is the UTC day shifted by 3 hours.
const ISTANBUL = 3 * 3_600_000;
const DAY = 86_400_000;

/** "YYYY-MM-DD" in the Europe/Istanbul calendar. */
export function istanbulDay(now: number): string {
  return new Date(now + ISTANBUL).toISOString().slice(0, 10);
}

/** Whole seconds until the next Istanbul midnight, when every counter starts again. */
export function secondsToNextDay(now: number): number {
  const t = now + ISTANBUL;
  return Math.ceil(((Math.floor(t / DAY) + 1) * DAY - t) / 1000);
}

export async function sha256hex(s: string): Promise<string> {
  const d = await crypto.subtle.digest("SHA-256", new TextEncoder().encode(s));
  return [...new Uint8Array(d)].map((b) => b.toString(16).padStart(2, "0")).join("");
}

/** The short id that names a token in lists and logs: the start of its hash, never the token. */
export const tokenId = (hash: string) => hash.slice(0, 12);

interface Counts {
  requests: number;
  usd: number;
}
interface TokenRecord {
  /** Optional; whatever the owner chose to tell tokens apart (a number will do). Not needed by the relay. */
  label?: string;
  issued: string;
  revoked?: string;
}

export type Admission =
  | { ok: true; day: string; id: string }
  | { ok: false; status: 401 | 402 | 429; retryAfter?: number };

const zero = (): Counts => ({ requests: 0, usd: 0 });

/** One instance holds everything. In the Worker it runs inside a single Durable Object, which handles one
 *  call at a time, so a check and its count cannot interleave with another request's. */
export class Ledger {
  store: Store;

  constructor(store: Store) {
    this.store = store;
  }

  /** Is the token known and not revoked? */
  async valid(tokenHash: string): Promise<boolean> {
    const t = await this.store.get<TokenRecord>(`token:${tokenHash}`);
    return !!t && !t.revoked;
  }

  /** Lets one request through and counts it, or says why not. */
  async admit(tokenHash: string, caps: Caps, now: number): Promise<Admission> {
    if (!(await this.valid(tokenHash))) return { ok: false, status: 401 };
    const day = istanbulDay(now);
    const id = tokenId(tokenHash);
    const total = (await this.store.get<Counts>(`day:${day}`)) ?? zero();
    if ((await this.store.get<boolean>("stopped")) || total.usd >= caps.globalUsd) return { ok: false, status: 402 };
    const mine = (await this.store.get<Counts>(`day:${day}:${id}`)) ?? zero();
    if (mine.requests >= caps.requestsPerToken || mine.usd >= caps.usdPerToken) {
      return { ok: false, status: 429, retryAfter: secondsToNextDay(now) };
    }
    mine.requests += 1;
    total.requests += 1;
    await this.store.put(`day:${day}:${id}`, mine);
    await this.store.put(`day:${day}`, total);
    return { ok: true, day, id };
  }

  /** Adds what an answer cost to the day it was admitted on. */
  async spend(day: string, id: string, usd: number): Promise<void> {
    if (!(usd > 0)) return;
    for (const key of [`day:${day}:${id}`, `day:${day}`]) {
      const c = (await this.store.get<Counts>(key)) ?? zero();
      c.usd += usd;
      await this.store.put(key, c);
    }
  }

  // Owner's operations (the /admin routes).

  /** A new tester token. It is returned once; only its hash is kept. */
  async issue(label: string | undefined, now: number): Promise<{ token: string; id: string; label?: string }> {
    const bytes = crypto.getRandomValues(new Uint8Array(24));
    const token = "ofl_" + btoa(String.fromCharCode(...bytes)).replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, "");
    const hash = await sha256hex(token);
    const record: TokenRecord = { issued: new Date(now).toISOString() };
    if (label) record.label = label;
    await this.store.put(`token:${hash}`, record);
    return { token, id: tokenId(hash), ...(label ? { label } : {}) };
  }

  async revoke(id: string, now: number): Promise<boolean> {
    for (const [key, t] of await this.store.list<TokenRecord>({ prefix: "token:" })) {
      if (tokenId(key.slice(6)) === id) {
        if (!t.revoked) await this.store.put(key, { ...t, revoked: new Date(now).toISOString() });
        return true;
      }
    }
    return false;
  }

  async tokens(): Promise<{ id: string; label?: string; issued: string; revoked?: string }[]> {
    const out = [];
    for (const [key, t] of await this.store.list<TokenRecord>({ prefix: "token:" })) out.push({ id: tokenId(key.slice(6)), ...t });
    return out;
  }

  async today(now: number) {
    const day = istanbulDay(now);
    const labels = new Map((await this.tokens()).map((t) => [t.id, t.label]));
    const perToken = [];
    for (const [key, c] of await this.store.list<Counts>({ prefix: `day:${day}:` })) {
      const id = key.slice(`day:${day}:`.length);
      const label = labels.get(id);
      perToken.push({ id, ...(label ? { label } : {}), ...c });
    }
    return {
      day,
      total: (await this.store.get<Counts>(`day:${day}`)) ?? zero(),
      perToken,
      stopped: !!(await this.store.get<boolean>("stopped")),
    };
  }

  /** The owner's switch: while stopped, every request gets the breaker's answer. */
  async setStopped(stopped: boolean): Promise<boolean> {
    await this.store.put("stopped", stopped);
    return stopped;
  }
}

/** The ledger's methods as the request handler calls them (directly in tests, through the Durable Object in the Worker). */
export type LedgerApi = Pick<Ledger, "valid" | "admit" | "spend" | "issue" | "revoke" | "tokens" | "today" | "setStopped">;
export const LEDGER_OPS = ["valid", "admit", "spend", "issue", "revoke", "tokens", "today", "setStopped"] as const;
