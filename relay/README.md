# Offload relay

## What it is

A relay is a tiny program on the internet that stands between the app and Claude. The app sends its request to
the relay with a tester's token instead of an API key; the relay checks it, adds your Anthropic key, and passes
Claude's answer straight back. Your key stays on the relay and never reaches anyone's phone, and each tester has a
daily limit, so nobody can run up your bill.

It runs as a Cloudflare Worker (the study, `docs/research/key_cost_speed_2026-12-09.md` section 3 (b), recommends
Cloudflare Workers or Deno Deploy; the app's side is `ios/OffloadKit/RELAY_CONTRACT.md`).

## What you need

| What | Cost |
|---|---|
| A Cloudflare account (cloudflare.com, sign up with email) | Free plan. No card. |
| Node.js 22.18 or newer on the Mac (`node --version`) | Free |
| In your Anthropic Console: a new workspace just for the relay, its own API key, and a monthly spend limit on that workspace (for example $50) | What the testers use: about $20 to $50 a month on Sonnet for five testers, $2 to $5 on Haiku (study, section 3) |

Cloudflare prices, **not verified** (developers.cloudflare.com could not be opened from where this was written; the
numbers come from search results that quote Cloudflare's pages):
- Free plan: 100,000 Worker requests a day and 100,000 Durable Object requests a day; the free daily limits reset at
  03:00 Istanbul time (00:00 UTC). Each app request uses one Worker request and two Durable Object requests, so the
  free plan carries tens of thousands of requests a day. Past a free limit, requests fail until the reset; nothing is
  charged.
- The only thing that could cost money is the Workers Paid plan, from $5 a month, which you would choose yourself
  only if the free limits ever became too small. Check the current prices on
  developers.cloudflare.com/workers/platform/pricing before paying anything.

Wrangler, Cloudflare's command line tool, is not installed by this folder: the steps below run it with `npx`, which
downloads it the first time.

## Deploy, step by step

In Terminal, from this folder (`relay/`):

1. `npx wrangler@4 login` — a browser window opens; allow access to your Cloudflare account.
2. `npx wrangler@4 deploy` — puts the relay online. At the end it prints its address, like
   `https://offload-relay.<your-subdomain>.workers.dev`. Write it down. (The first time, Cloudflare may ask you to
   pick the `<your-subdomain>` part.)
3. `npx wrangler@4 secret put ANTHROPIC_API_KEY` — paste the relay workspace's API key when asked. It is stored
   encrypted at Cloudflare; nobody can read it back, not even you.
4. Make an admin password: `openssl rand -base64 32`, copy what it prints, then
   `npx wrangler@4 secret put ADMIN_SECRET` and paste it. Keep it in your password manager.
5. Check it: open `https://offload-relay.<your-subdomain>.workers.dev/v1/models/x` in a browser. It should say
   `authentication_error` (no token given), which means the relay is up.

To use the admin commands below, first tell the terminal where the relay is and the admin password (once per
terminal window):

```
export RELAY_URL=https://offload-relay.<your-subdomain>.workers.dev
export RELAY_ADMIN_SECRET=<the admin password from step 4>
```

## Testers' tokens

- Issue one: `npm run admin -- issue` or `npm run admin -- issue 3`. It prints a token starting with `ofl_` and an
  `id`. The token is shown only this once (the relay keeps only a fingerprint of it); send it to the tester
  privately.
- The label after `issue` is optional and yours to choose, only so you can tell tokens apart in the lists: a number
  ("1" to "5") is enough. The relay does not need a tester's name and works the same without a label. Keep who has
  which number in your own notes, not on the relay.
- See all: `npm run admin -- tokens` (id, label if you gave one, when issued, when revoked).
- Revoke one: `npm run admin -- revoke <id>` with the 12-character id from the list. From that moment her app is
  refused (it shows the calm "key not accepted" state and keeps her words).

## Limits

They are in `wrangler.jsonc`, under `"vars"`:

| Setting | Default | Meaning |
|---|---|---|
| `DAILY_REQUESTS_PER_TOKEN` | 150 | requests one tester may make in a day (a turn is about 1 to 2 requests) |
| `DAILY_USD_PER_TOKEN` | 1.00 | dollars one tester may use in a day |
| `GLOBAL_DAILY_USD` | 5.00 | dollars all testers together may use in a day; past it everyone gets "spend limit" |

Change a number, save, and run `npx wrangler@4 deploy`. Days follow the Istanbul calendar and start again at
midnight. A tester over a limit sees the app's calm "limit" state and their words are kept for later. The dollar
figures are estimates from the token counts in Claude's answers at the published prices; the real bill is in the
Anthropic Console, and the workspace's spend limit there is the hard floor under all of this.

If the app's cache warm-up is turned on (`AgentConfig.warmCache`, off by default), the app sends one extra request
when the tester starts speaking after a pause of four minutes or more. It asks Claude for no answer, only to have
the prompt ready, and it counts here like any request: one against `DAILY_REQUESTS_PER_TOKEN` and a small amount
against the dollars (at most about $0.001 on Haiku). A tester who speaks in twenty separate sittings a day uses
twenty of the 150 requests on warm-ups; raise the number if testers reach it.

## Today's spend

`npm run admin -- today` shows today's requests and dollars, in total and per tester. The Anthropic Console's usage
page shows the real bill.

## Turning it off at once

- `npm run admin -- stop` — every request is refused immediately with "spend limit" (the app keeps the words).
  `npm run admin -- start` turns it back on.
- Stronger: in the Anthropic Console, delete the relay workspace's API key. Nothing can use it after that.
- Remove the relay completely: `npx wrangler@4 delete`.

## What the app needs afterwards

1. The relay's address: `https://offload-relay.<your-subdomain>.workers.dev`, set as the app's relay connection
   (`Connection.relay(baseURL:)`).
2. One token per tester, entered in the app where an API key would otherwise go.

## When the agent's prompt changes

The relay only accepts the app's own system prompt and tools (so your key cannot be used for anything else). The app
sends one of sixteen: Turkish or English, each with reminders off (the app's default today, prompt version ending in
`+no-reminders`) or on (once the app sends notifications), each of those with the bot's memory off (the default)
or on (version ending in `+memory-...+memory-tools-...`, once "Bildiklerim" ships), and each of those with things
said in order off (the default) or on (version ending in `+relations-...+relations-tools-...`). All sixteen must be
accepted. When a new app build changes `agent_system.txt`, `agent_tools.json`, `agent_memory.txt`,
`agent_memory_tools.json`, `agent_relations.txt`, `agent_relations_tools.json`, or how `Agent.swift` builds them:

1. `npm run prompt-hash` prints the sixteen new fingerprints.
2. Add them to `PROMPT_HASHES` in `wrangler.jsonc` (comma separated). Keep the old ones while testers still have
   the old build; remove them later.
3. `npx wrangler@4 deploy`, before testers get the new build.

`npm test` fails while the current prompts' fingerprints are missing from `wrangler.jsonc`, as a reminder.

## What passes through, and what is kept

Words that can go into the app's privacy text:

> When you speak or type to Offload, the app sends your words, a summary of the things Offload holds for you (their
> titles, times and notes), the current date and time, and the last minutes of your conversation with the assistant
> to Offload's relay, which runs on Cloudflare. The relay passes them to Anthropic, the company that makes the Claude
> AI model, and passes Anthropic's answer back to your phone. The relay does not store or log what you said or what
> came back. For each request it keeps only counts: a fingerprint of your install token, how many requests were made
> today, an estimate of what they cost, and, in its log, the answer's status, how long it took and how many tokens it
> used. These counts exist so each install stays within a daily limit. Anthropic and Cloudflare each process the
> request as service providers under their own terms.

Exactly what the relay does, for checking the text above:

- **Passes through, not stored:** the request body (the app's prompt, his words, the view of his things, the date
  and time, the conversation so far) and Claude's answer, streamed or whole.
- **Kept in the relay's storage:** for each token, a SHA-256 fingerprint of it, the label you gave it if any (your
  choice, a number will do; no name is needed) and when it was issued or revoked; for each day and each token, the
  number of requests and the estimated dollars; the same two numbers for the day in total; and whether you pressed stop. No bodies, no IP addresses, no model answers.
- **Logged** (one line per request, visible only live with `npx wrangler@4 tail`, not stored by this code): the
  token's 12-character id, the status code, the time taken in milliseconds, and the four token counts.
- **Never logged or returned:** the API key, the token itself.
- Not covered by this code: what Cloudflare itself records about traffic to Workers (for example IP addresses in its
  own systems) and how long Anthropic keeps API requests. Neither was verified; check both before writing the final
  privacy policy.

## What the relay refuses

Before anything reaches Claude, as `RELAY_CONTRACT.md` asks:

| Request | Answer |
|---|---|
| missing, unknown or revoked token | 401 `authentication_error` |
| any path other than `POST /v1/messages` and `GET /v1/models/{model}` | 404 `not_found_error` |
| a model other than `claude-sonnet-5-5` or `claude-haiku-5-5`; `max_tokens` above 4000; `max_tokens` 0 in anything but the app's cache warm-up (one fixed shape: the placeholder message `warmup`, tools on auto, an effort, no `stream`, no top-level `cache_control`; see `RELAY_CONTRACT.md`); a top-level field the app does not send; a system prompt and tools whose fingerprint is not in `PROMPT_HASHES`; a body that is not JSON | 400 `invalid_request_error` |
| a body over 512 KB (524,288 bytes; checked on `content-length` and on the bytes received) | 413 `request_too_large` |
| a tester's daily requests or dollars used up | 429 `rate_limit_error`, `retry-after` = seconds to Istanbul midnight |
| the day's total dollars used up, or stopped by you | 402 `billing_error` |

The relay sends the app's body to Claude byte for byte, with your key and API version `ANTHROPIC_VERSION` as the only
headers; nothing else the app sent is forwarded. Claude's answers and errors come back with their own status, and
only the `content-type`, `retry-after` and `request-id` headers, with two exceptions answered 502 `api_error`: Claude
cannot be reached, or Claude answers 401 or 403. A 401 or 403 from Claude means your key is wrong, revoked or out of
its workspace, not the tester's token, so the tester sees a passing server trouble and never "key not accepted". The
real status is in the relay's log (`npx wrangler@4 tail`); if every request shows 401 or 403 there, put a working
key in with `npx wrangler@4 secret put ANTHROPIC_API_KEY`.

## For developers

- `npm install && npm test` runs the tests with Node's own test runner; there are no dependencies.
- `src/relay.ts` is the request handler (pure functions over Request and Response, network and storage injected),
  `src/ledger.ts` the tokens and counters, `src/index.ts` the Cloudflare wiring (Worker entry and the one Durable
  Object), `scripts/` the admin and prompt-hash commands.
- The prompt fingerprint is SHA-256 over `{"system": ..., "tools": ...}` re-encoded with keys sorted at every level,
  so it depends on the content, not on how the app formatted the JSON.
- `scripts/prompt-hash.ts` rebuilds `system` and `tools` from the prompt files the way `Agent.swift` does, including
  what reminders off removes (the system line starting "- The app reminds him by itself"; `remind_minutes` and
  `remind_said` in every tool's schema; two phrases in the tool descriptions). On 2026-12-09 its four hashes were
  checked against the `system` and `tools` that the Swift code itself built (`Agent.body` with `AgentConfig`,
  compiled with the Swift toolchain on Linux): all four equal. If `Agent.tools(reminders:)` or
  `Agent.system(_:reminders:)` changes, change the script with it; `npm test` checks that nothing with "remind" is
  left in the off prompt.
- With the bot's memory on (`AgentConfig.memory`, off by default) the script adds what `Agent.swift` adds: a newline
  and `agent_memory.txt` after the system text, before the language line, and the tools of `agent_memory_tools.json`
  after the others. On 2026-12-10 all eight hashes were checked against what the Swift code built: equal, and the
  four without memory are the ones published before.
- With things said in order on (`AgentConfig.relations`, off by default) the script adds what `Agent.swift` adds: a
  newline and `agent_relations.txt` after the memory section (or after the system text when memory is off), before
  the language line, and the fields of `agent_relations_tools.json` (`after`) in the schemas of `add` and `edit`. On
  2026-12-10 all sixteen hashes were checked against what the Swift code built: equal, and the eight without
  relations are the ones published before.

## Unverified

Checked against current documentation on 2026-12-09:
- Anthropic: the streaming events and that `message_delta` usage is cumulative (platform.claude.com streaming page);
  error types and statuses (Claude API skill reference); prices (the study, read from the pricing page that day).

Not verified (developers.cloudflare.com could not be opened from here; written from memory, some backed only by
search result summaries):
- The `wrangler.jsonc` format, `compatibility_date`, and `migrations` with `new_sqlite_classes` (search results say
  the free plan requires SQLite-backed Durable Objects declared this way).
- The Worker and Durable Object interfaces used in `src/index.ts`: `fetch(request, env, ctx)`, `ctx.waitUntil`,
  a Durable Object class with a `fetch` method, `state.storage.get/put/list`, `idFromName`/`get`/`stub.fetch`, and that
  a Durable Object handles storage calls one at a time (what makes check-and-count atomic).
- That a Worker passes a streamed body to the phone chunk by chunk without buffering, and that `ctx.waitUntil` work
  registered before a streamed answer may finish after it. The tests prove the code does not buffer; they do not
  prove Cloudflare's network does not. Try one streamed turn on a phone before relying on it.
- That the stream tap stays within the free plan's CPU time per request (10 ms in search results).
- That `wrangler secret put` takes effect without a new deploy, and the `workers.dev` address form.
- Every Cloudflare price and limit above.
- The code has never run inside Cloudflare's runtime: the project rules require Eren's yes before installing
  Cloudflare's local runtime (wrangler or its test pool), so the tests run in plain Node against the same handler.
- That the fingerprint matches what the app really sends from a phone: it matches what the kit's Swift code builds
  (checked on Linux, see "For developers"), but not a body captured from the app on a device. A captured body from
  the developer log would settle it.
