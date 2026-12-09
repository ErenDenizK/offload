# Key, cost and speed: what it takes for someone else to use the app (2026-12-09)

Question from the owner (2026-12-09): the app needs an API key today; can it really be used by someone who is not
him; he will raise the budget if needed; measure and optimise time and cost as far as it makes sense; leave him
only what needs his money or his accounts.

Sources read: `ios/OffloadKit/Sources/OffloadKit/Agent.swift`, `Conversation.swift`, `Session.swift`,
`URLSessionTransport.swift`, `ios/Offload/Offload/Platform/Keychain.swift`, the settings key page,
`docs/ROUTE.md` ("The slow turn", stage 5), `docs/research/evals_2026-12-06.md`, and the three scorecards in
`ios/reports/evals_2026-12-06/`. API facts come from the `claude-api` skill (cached 2026-11-03) and from the
current documentation fetched today (links at the end). Anything else is marked "not verified".

## 0. Facts first

### What the code does today
| Point | What the code does | Where |
|---|---|---|
| Model | `claude-sonnet-5-5`, effort `medium`, thinking left at the model default (adaptive), `max_tokens` 16000 | `ModelConfig`, `Agent.body` |
| Transport | one non-streamed `POST /v1/messages` per round, 90 s timeout, up to 8 rounds per turn | `Agent.run` |
| Key | pasted by the user, stored in the Keychain (this device only, not synced), sent as `x-api-key` | `Keychain.swift`, `Agent.headers` |
| Cache | explicit `cache_control` on the one system block (caches tools + system), plus top-level automatic caching (moves a breakpoint over the growing conversation). Both 5 minutes | `Agent.body` |
| Prefix | tools are frozen bytes (`agent_tools.json`, 15 tools); system is a frozen file plus one fixed language line; JSON encoded with sorted keys | `Agent.tools`, `Agent.system`, `Agent.encode` |
| Per-turn content | "now:" line, the view (only when his things changed), his words, and tool results owed from the last turn: all inside the new user message, after the breakpoint | `Conversation.begin` |
| Conversation | append-only; ends after 16 turns, 10 idle minutes, or at midnight; then a new one starts with an empty history | `Conversation.isStale` |
| Undo | the Session applies the whole turn's operations as one undoable step after the turn ends | `Session.receive` |

### Prices (fetched today, platform.claude.com pricing page)
| Model | Input | 5 min cache write | 1 h cache write | Cache read | Output |
|---|---|---|---|---|---|
| Sonnet 5.5 | $2.00 / MTok | $2.50 | $4.00 | $0.10 | $10.00 |
| Haiku 5.5 (prompts up to 100,000 tokens) | $0.10 | $0.125 | $0.20 | $0.01 | $0.50 |

Check: the Sonnet scorecard's tokens at these prices give 0.2114 + 0.1927 + 0.0021 + 0.6879 = $1.094, equal to the
scorecard's `costUSD`. The Haiku tokens give $0.0917, also equal. So the prices above are the ones the runs paid.

Other facts used below (all from today's docs): the minimum cacheable prefix is 512 tokens on both models; the
cache lives 5 minutes (or 1 hour at the higher write price), measured from the start of the request, and each read
refreshes it for free; caches are isolated per workspace and never shared across organizations; a `tool_choice`
change invalidates only the messages cache; a 1 hour entry must come before any 5 minute entry; cache reads do not
count toward input rate limits; `max_tokens` does not count toward output rate limits.

### The scorecards (prompt agent-2026-11-30.1, 73 cases x 3 runs = 231 turns; the owner's "219" is a slip)
| | Sonnet medium | Sonnet low | Haiku medium |
|---|---|---|---|
| Passed | 62/73 | 66/73 | 60/73 |
| Requests per turn | 1.25 | 1.22 | 1.44 |
| Turn p50 / p95 | 2.8 s / 6.7 s | 2.6 s / 5.6 s | 2.5 s / 6.6 s |
| Cache read / write / uncached input / output (tokens, whole run) | 2,114,079 / 77,060 / 1,054 / 68,787 | 2,048,820 / 88,276 / 1,038 / 64,923 | 2,378,248 / 123,966 / 1,120 / 104,607 |
| Cost of the run | $1.094 | $1.077 | $0.092 |
| Per turn | $0.00474 | $0.00466 | $0.00040 |

Prompt per request: about 7,600 tokens (Sonnet 7,612, Haiku 7,518), almost all of it tools and system. Output per
turn: 298 tokens on Sonnet, 453 on Haiku (thinking included). The later 70/73 runs (prompt .3) have no token
counts in the repo; the numbers below assume they are similar (not verified).

## 1. Cost per user

### Share of cached input, and whether the cache is hit across turns
- In the eval runs 96.4% of Sonnet's input tokens were cache reads (95.0% on Haiku). In dollars the Sonnet run was
  63% output, 19% cache reads, 18% cache writes. So in the evals, output (thinking included) is the bill.
- The evals hit the cache because the 231 turns ran back to back and every case shares the same tools and system:
  the 7,600-token prefix was always warm.
- Real use differs. The code builds the prefix correctly (frozen tools, frozen system, sorted keys, an append-only
  history, everything per-turn after the breakpoint), so a turn that starts less than 5 minutes after the previous
  request reads the whole prefix. A turn after a longer pause finds nothing: the first request writes all ~7,600
  tokens at the write price. With one key per user (today's model) nobody else keeps his prefix warm, so for a
  normal user most first requests of a burst are cold. The 10 minute conversation reset does not matter for cost:
  by then the 5 minute cache is gone anyway.
- Nothing in the request breaks the prefix between turns. Two small things only touch the messages tier: the last
  request past 8 rounds sends `tool_choice: none` (messages cache only, rare) and `closeTools` edits the last
  message (after the breakpoint, harmless).

### The arithmetic
- Warm turn = the eval's cost per turn: Sonnet $0.00474, Haiku $0.00040.
- Cold turn = warm turn plus the first request's ~7,600 tokens paid as a write instead of a read:
  - Sonnet: 7,612 x ($2.50 - $0.10) / 1M = $0.0183, so a cold turn is $0.0230 (about 5 times a warm one).
  - Haiku: 7,518 x ($0.125 - $0.01) / 1M = $0.00086, so a cold turn is $0.00126 (about 3 times).
- Assumption (not measured; the phone log will tell): turns come in bursts of two to four within 5 minutes. Light =
  10 turns in 5 bursts, normal = 30 in 10, heavy = 80 in 20. One cold turn per burst, the rest warm.

| User | Sonnet per day | Sonnet per month (30 days) | Haiku per day | Haiku per month |
|---|---|---|---|---|
| Light: 5 x 0.0230 + 5 x 0.00474 | $0.139 | $4.16 | $0.0083 | $0.25 |
| Normal: 10 x 0.0230 + 20 x 0.00474 | $0.325 | $9.74 | $0.021 | $0.62 |
| Heavy: 20 x 0.0230 + 60 x 0.00474 | $0.744 | $22.33 | $0.049 | $1.47 |
| Bounds, light / normal / heavy, all turns warm | | $1.42 / $4.26 / $11.37 | | $0.12 / $0.36 / $0.95 |
| Bounds, all turns cold | | $6.90 / $20.70 / $55.21 | | $0.38 / $1.14 / $3.03 |

Not counted: his real view is likely larger than the fake views (more things), which adds writes; a real day may
have more two-request turns than the cases. Both move the numbers up, by an unknown amount until the phone log
has real token counts.

### Changes that would cut cost or time
| Change | Expected effect | Risk | Verdict |
|---|---|---|---|
| Order of the request's blocks | Already right: tools, system (breakpoint), then history, then the new message. Nothing to gain | none | no change |
| 1 hour lifetime on the system breakpoint (`ttl: "1h"` on the explicit marker; the top-level automatic one stays 5 minutes, which the ordering rule allows) | A cold write costs $0.0297 extra instead of $0.0183 on Sonnet, but any burst within the hour reads. Pays off when a user has two or more bursts in an hour: e.g. two bursts 30 minutes apart cost $0.0344 + $0.0047 = $0.039 instead of 2 x $0.0230 = $0.046 | costs more for users who speak once an hour or less | do it only with a key per user, and only after the phone log shows the start-to-start gaps between bursts; not needed behind a shared relay key (below) |
| One shared key behind a relay | All users share one workspace, so the 7,600-token prefix stays warm whenever anyone spoke in the last 5 minutes. Per-turn cost falls toward the eval's warm rate: Sonnet normal user from $9.74 to about $4.26 a month, Haiku from $0.62 to $0.36 | needs the relay of section 3 | the largest structural saving; it comes with the relay |
| Pre-warm when the mic opens: a `max_tokens: 0` request with the same tools, system, thinking and effort, `cache_control` only on the system block, not streamed (both rules from the caching docs) | moves the 7,600-token cold write off the critical path while he speaks; costs one extra read ($0.0008 on Sonnet) when the cache was already warm | must match the real request's settings exactly or it warms an entry nobody reads | worth a measured try for speed, not for cost |
| Trim the view | the view is sent only when his things change, so it is a small share; real size unknown | dropping something the agent needs | measure the real view size first |
| Trim the system prompt or tools | 10% shorter prompt saves about 10% of a cold write ($0.0018 per cold Sonnet turn) | the prompt is load-bearing (every eval fix lives there) | not now |
| Haiku for plain captures, Sonnet for hard turns | see below | see below | not now; decide one model from a fresh Haiku run |
| `max_tokens` 16000 to 4000 | no cost change on normal turns (only actual tokens are billed and `max_tokens` does not count toward rate limits). It caps a runaway: the worst case per request on Sonnet falls from $0.16 (16,000 x $10 / 1M) to $0.04. The largest output in the evals is about 500 tokens per turn | a truncated answer becomes a "keep on stage" failure; 8 times headroom makes that very unlikely | do it, and enforce the same cap at the relay |
| Effort `low` | measured: output 6% lower, time the same, quality the same | none seen | a small win; keep as an option, not a priority |
| Thinking off up front: Sonnet `thinking: {type: "between_tools"}` (allowed at effort `high` or below); Haiku `thinking: {type: "disabled"}` (allowed at `high` or below) | removes the thinking before the first tool call: fewer output tokens (the largest share of the warm bill) and an earlier first tool call | a direct quality trade; must pass the 73 cases | measure (section 4); the most promising time and cost lever after the relay |

### A Haiku/Sonnet router
How it could decide: (a) code reads his words before the request (a plain capture: no question, no "o", no
overview words) and picks Haiku; (b) Haiku first, Sonnet only when a kit gate refuses or the turn needs a second
round; (c) per-user choice.

What the eval failures say (old prompt): the cases Haiku failed and Sonnet passed are l02 (wrong day), c01
(dated instead of undated), c09 and n04 (a fixed time instead of a thing at a time), and l26 (did not ask).
Four of these five are plain captures with a day or a time: exactly the turns a router would send to Haiku. The
failures both models share (l14, l21, c04, c17, n07, n10, a02) are the hard ones. So the data does not support
"plain captures to Haiku". Option (b) doubles the wait on the turns that escalate. A router also splits the
cache: caches are per model.

Recommendation: no router. Run Haiku on the current prompt and kit (the kit fixes of 2026-12-06 may remove most of
its date and time failures). If Haiku reaches 68 or more of 73 with no failure that changes his things without his
word, Haiku becomes the model for other people (12 times cheaper, same turn time). Otherwise Sonnet, and the
relay's shared cache is the cost lever.

## 2. Perceived speed

### What streaming gives
Today the app sees nothing until the last byte of the last request. A turn is mostly one request of about 2.6 s.
With `"stream": true` the response arrives as events; the first tool call's name is known when its block starts,
which is after the model's up-front thinking and before the tool's arguments and the closing `say`. How much
earlier that is has not been measured: section 4 measures time to first event, time to first tool name, and time
to the end, on the same cases. With thinking up front (today), the first tool name comes only after the thinking
ends, so `between_tools` and streaming together are the pair to test.

### The events the app would act on (streaming docs, fetched today)
| Event | What the app does |
|---|---|
| `message_start` | note time to first byte; nothing visible |
| `content_block_start` with `type: thinking` | nothing new (the bot is already "thinking"); with the default display the block carries no text |
| `content_block_start` with `type: tool_use` (carries `id` and `name`, input empty) | stage 1: the bot reacts to the name: `add`/`move`/`edit`/`close` a placing gesture, `view`/`thing` a looking gesture, `ask` a question face, `propose` a draft forming, `say` speaking |
| `content_block_delta` with `input_json_delta` | append `partial_json` to that block; the API buffers each key and value until it is complete unless `eager_input_streaming` is set on the tool |
| `content_block_stop` | the block's input is complete: parse it; stage 2 may show a preview |
| `message_delta` | `stop_reason` (`tool_use`, `end_turn`, `max_tokens`, `refusal`) and cumulative usage |
| `message_stop` | the response is whole: hand the reassembled message to `Conversation.receive` exactly as today |
| `ping` | ignore |
| `error` (for example `overloaded_error`) | map to today's failures (`overloaded` and so on), same hold policy |
| any unknown event | ignore (the docs say new event types may be added) |

### What must change
In `Agent.swift` and the transport:
1. `Transport` gets a second method that returns the response as a stream of server-sent events
   (`URLSession.bytes(for:)` plus a small line parser in the kit). The canned and test transports replay recorded
   event files.
2. `Agent.body` adds `"stream": true`. Streaming is a transport option, not part of the cached prefix.
3. An accumulator rebuilds the same `content` array the non-streamed answer has (thinking blocks with their
   signatures, tool calls with their parsed inputs, text). `Conversation.receive` does not change; a test asserts
   that the rebuilt message equals the non-streamed one for the same fixture.
4. A new optional callback `progress: (AgentProgress) -> Void` with three cases: `toolStarted(name)`,
   `toolReady(name, input)`, `requestDone(round)`.
5. The 90 s whole-request timeout becomes an idle timeout between events (for example 20 s), plus the same overall
   cap.
6. The developer log stores the rebuilt message as the response body, so replay and evals keep working.

In the Session state machine (`Session.swift`):
1. A new event `.assistProgress(token, AgentProgress)`. It changes only presentation (`thinking(words)` gains an
   optional hint), never `state`, and is ignored when the token is not the one in flight (the "no late answer
   after an erase" rule of decision §69 applies to progress too).
2. Applying the turn stays where it is: at the end, as one undoable step.

### The risks
- A tool call shown before the later ones arrive: one message can hold `add` then `say`, and the kit can hold the
  `add` for his yes, or refuse it (date gate, consent gate), after which the model corrects itself in a second
  round. Anything applied early could flicker or be wrong. So nothing is applied early: stage 2 shows a preview on
  a scratch copy, the real change still happens once at the end.
- Undo as one unit: kept, because the apply point does not move. A turn that begins with `undo` or `apply` gets no
  preview (what they refer to is not in the stream).
- A stream that breaks in the middle: the partial message is thrown away and the turn fails as today (held for
  later). Nothing partial reaches the history.
- `max_tokens` or `refusal` with a tool block open: never run that block (the docs say a refusal can cut a tool
  input short).
- With `eager_input_streaming` the API no longer validates the input; the kit's own decoder already checks every
  input, so this is acceptable only on `say`, and only in stage 3.

### The staged plan
| Stage | What he sees | What changes | Measured by |
|---|---|---|---|
| 0, no model | the bot reacts the moment the final transcript arrives (a lean, a glance, "bende"); his words become a neutral held chip at once | app only; the transcript event already exists | his eye; time from end of speech to first reaction under 300 ms |
| 1 | the bot visibly reacts as soon as the first tool call's name is known (placing, looking, asking) | streaming transport, accumulator, progress callback, the Session event; no state change | time to first tool name vs time to end, same run (section 4) |
| 2 | a ghost of the thing appears where it will land when the `add`/`move` block is complete; it settles when the turn ends | preview on a scratch copy of the working state; commit unchanged | how often a preview differs from the final placing (must be near zero) |
| 3 | the bot's line appears as soon as the `say` block is complete, before the response closes | show the line at `content_block_stop` of `say`, after the voice check passes on the full text (streaming the text word by word would show lines the voice check later rejects) | gain is small; only if stage 1 and 2 leave a visible gap |

### What needs no model at all
- The reaction at the end of speech (stage 0). This is what the ROUTE target "the bot reacts within one second"
  asks for, and it costs nothing.
- Optimistic holding: his words appear at once as a held chip ("bende") and move to their place when the turn ends.
  A guessed placement (the core's date reader could guess a day) is not recommended: a wrong guess that then jumps
  feels worse than a calm held chip, and the promise is "I'm holding it".
- The wait before the request: send on the final transcript instead of waiting for a silence timer, if the phone
  log shows that wait is long.
- Pre-warming the cache while he speaks (section 1): it needs the API but not an answer.

## 3. Using the app without owning an Anthropic key

### (a) Bring your own key, with a much better guided step
Facts (docs): the API has no free tier and no trial; the minimum credit purchase is $5; a new organisation may
start in an "Evaluation" tier with lower limits. A stranger must: create a Console account, add a card, buy
credit, create a key, paste it. Helps: a deep link to the key page, detecting a key on the clipboard (`sk-ant-`),
the existing free key check (`GET /v1/models`). $5 lasts a normal user about 15 days on Sonnet ($9.74 a month) or
about 8 months on Haiku ($0.62). Honest view: fine for developers, a wall for most strangers; their data and bill
are their own, which is the cleanest privacy story. Keep it as an "own key" option, not the main path.

### (b) A small relay that holds the owner's key
How it works: the app sends the same request body to the relay instead of api.anthropic.com, with an install token
instead of a key. The relay checks the token and the body, adds the key, streams the answer back unchanged, and
counts the usage it sees.

Requests at "normal" use (30 turns x 1.25 requests): 5 users about 190 a day, 50 users about 1,900, 500 users about
18,800 (about 560,000 a month).

Host cost (the session's network blocks developers.cloudflare.com and the other hosts' pages were not opened, so
every price in this table is from memory and **not verified**; check each before paying):
| Host | 5 users | 50 users | 500 users | Account and payment | Notes |
|---|---|---|---|---|---|
| Cloudflare Workers | free plan | free, or $5 a month once counters need many writes | $5 a month (paid plan) | Cloudflare account; card only for the paid plan | billed by CPU time, not by time spent waiting on the upstream, which suits a streaming proxy; counters in KV or a Durable Object |
| Deno Deploy | free | free | free or a small paid plan | Deno account (GitHub sign-in) | built-in KV for counters; plain TypeScript with a built-in test runner |
| Vercel | Hobby plan is for non-commercial use only | Pro, about $20 per member a month | same | Vercel account, card for Pro | function duration limits matter for streaming |
| Fly.io | a few dollars a month | same | same | account with a card | a small always-on VM; we run the process |
| A tiny VPS | about $4 to $6 a month | same | same | provider account, card | we run TLS, updates and uptime ourselves |

The host is a rounding error next to the API bill. API bill through one relay (shared warm cache, normal users;
with 5 users the cache is often cold, so the range is wider):
| Users | Sonnet 5.5 per month | Haiku 5.5 per month |
|---|---|---|
| 5 | $21 to $49 | $2 to $3 |
| 50 | about $215 to $300 | about $18 to $25 |
| 500 | about $2,100 | about $180 |

Spend caps (docs): the Start tier caps monthly spend at $500, Build at $1,000, Scale at $200,000. So 500 users on
Sonnet do not fit the lower tiers; on Haiku they fit Start. A workspace can have its own spend limit and rate
limits, which is the hard backstop for a relay key.

Authenticating the app without accounts:
| Method | What it gives | Needs |
|---|---|---|
| Per-tester invite token (random, revocable, typed or opened from a link) | enough for five known people | nothing beyond the relay |
| App Attest (Apple docs, fetched today): a key in the Secure Enclave, attested once by Apple against a server challenge; the server then can require an assertion (a signature) on any request; there is no limit on assertions; keys do not survive reinstall or device migration; simulators and most extensions are not supported | proves the request comes from a genuine copy of the app on a real device; the relay then issues its own short-lived install token | Apple Developer Program (also needed for TestFlight); an App ID; server code that verifies the attestation |
| DeviceCheck two bits | mark a device as blocked across reinstalls | not verified today (the page was not read) |
| Per-device daily caps | a ceiling per install: for example 150 requests and a token budget per day | a small counter store at the relay |

Abuse and runaway bills, in layers:
1. The relay accepts only `POST /v1/messages`, only the allowed model ids, `max_tokens` at most 4000, and only a
   system prompt and tool list whose hash matches a published prompt version. The key can then only run Offload's
   agent, never act as a free general Claude proxy.
2. Per-device daily caps (requests and tokens, counted from each response's `usage`).
3. A global daily dollar breaker: past it the relay answers with the existing "spend limit" failure, which the app
   already shows calmly and holds the words.
4. The Anthropic workspace spend limit: the hard floor under everything.

What personal data passes through, and the privacy text: his transcribed words, the view of his things (titles,
times, notes), the current date and time, and the last ten minutes of conversation pass through the relay to
Anthropic. The relay must store no bodies: only a device hash, time, status and token counts. The privacy text must
name Anthropic as the AI processor and the relay host as a second processor, say that words and the view leave the
phone for each turn, and say nothing is kept by the relay. Anthropic's retention period for API inputs and outputs
was not verified today.

Streaming through it: the relay passes the event stream through as it comes; the app's stream parser is the same
for direct and relay. That host platforms forward a streamed body unbuffered was not verified today.

### (c) On-device and Apple's Foundation Models
Facts (Apple's Foundation Models docs, fetched today): the on-device model has a context of "4-8K" tokens and
Apple advises "no more than three to five tools per request"; it supports tool calling and guided generation;
it needs a device that supports Apple Intelligence; its language support follows Apple Intelligence's list (that
list, on support.apple.com, is blocked here, so Turkish support is **not verified**). A larger server model through
Private Cloud Compute (32K context, reasoning levels, a daily per-person limit, no API key) exists only on iOS 27
and later, with a managed entitlement Apple must grant.

Plainly: on iOS 26 the on-device model cannot run this agent. Our tools and system prompt alone are about 7,600
Claude tokens and 15 tools; the whole contract would not fit, and its tool calling in Turkish is unmeasured. It
could at most do a small side job (for example a guess for an optimistic preview), and only after it passes the
same cases, which is not worth it now. Private Cloud Compute is the one option that would remove the key and the
bill entirely; it is worth one test run when the app can require iOS 27, not before.

### (d) TestFlight only, with a shared capped key
The owner's key (in its own workspace with a low spend limit, for example $30 a month) is built into the test app.
Fast and needs no server, but anyone with the build can extract the key and use it for anything up to the cap, and
revoking it breaks every tester at once. Whether Anthropic's terms allow shipping a key inside a client was not
verified today. Acceptable for a week at most, if the relay is late.

### Recommendations
**Five first testers: (b) a small relay with per-tester invite tokens**, on Cloudflare Workers or Deno Deploy (free
plan), with a dedicated Anthropic workspace and a spend limit. The same code becomes the public path, the key never
leaves the server, and his own usage keeps the shared cache warm for them. Model: Haiku if section 4 step 1 passes,
else Sonnet.

What the owner gives:
| Item | Money | Account |
|---|---|---|
| Apple Developer Program (needed for TestFlight in every option) | yearly fee, amount not verified today | his Apple ID |
| A relay host account (free plan) | $0 | Cloudflare or Deno |
| A new workspace in his existing Anthropic Console, its own key, a spend limit of $50 a month | about $20 to $50 a month on Sonnet, $2 to $5 on Haiku | none new |

**A public release: (b) the same relay plus App Attest, per-device caps and the global breaker; (a) kept as an
"own key" option for those who want it.** Haiku as the default if the eval holds. What the owner gives: the same as
above, plus a decision on the monthly ceiling (at 500 normal users about $180 a month on Haiku or about $2,100 on
Sonnet, which needs the Scale tier); a public privacy policy page; whether strangers ever pay (an in-app purchase is
a later money decision, not needed for a free test).

What the lead and the Mac session can build now, without him:
| Who | What |
|---|---|
| lead | the relay's code and tests (request checks, prompt-hash allowlist, invite tokens, counters, breaker, stream pass-through), run locally against a fake upstream; no deploy, no account. Installing a runtime or CLI for it (Deno, wrangler) needs his yes first, per the project rules |
| lead | in the kit: an `Auth` choice (`apiKey` or `relayToken`) behind the existing `Transport` protocol, so direct and relay differ only in base URL and one header; the streaming transport, accumulator and progress callback with fixture tests; `max_tokens` 4000; an Evals flag for thinking mode and for streaming timings |
| lead | the privacy text draft and the guided own-key step's copy |
| Mac | the Session's progress event and the bot's stage 0 and stage 1 reactions; a developer toggle between direct and relay; the stage 2 ghost after stage 1 is measured |

## 4. Measurement plan for the Mac session, in order
Each step runs the current setup beside the change in the same run where a comparison is made. Spend caps assume
today's prices.

| # | Run | Why | Expected cost | Cap |
|---|---|---|---|---|
| 1 | Haiku 5.5, effort medium, current prompt and kit, 73 x 3 | decides the model for other people (section 1) | about $0.10 | $0.50 |
| 2 | Haiku 5.5 with `thinking: {type: "disabled"}`, 73 x 3 | the cheapest and fastest setting; is quality kept | about $0.08 | $0.50 |
| 3 | Sonnet 5.5 with `thinking: {type: "between_tools"}`, effort medium, beside plain Sonnet medium, 73 x 3 each | output tokens and first tool call earlier; quality | about $2.20 for both | $3.00 |
| 4 | Streaming timings: Evals with a `--stream` flag logging time to first event, to first `tool_use` start, to first complete tool call, to the end; Sonnet medium and the best of 2 or 3, 73 x 1 each, interleaved | sizes stage 1 before the app work | about $0.50 | $1.00 |
| 5 | Cold vs warm cache: 10 turns sent more than 5 minutes apart, 10 turns back to back; record `cache_creation_input_tokens` and the time of each | confirms the cold-turn cost and its extra seconds; tests a `max_tokens: 0` pre-warm on 5 of the cold ones | about $0.30 | $0.50 |
| 6 | On his phone, his normal use, no extra spend: per turn the wait from end of speech to send, each request's time and usage, rounds, the start-to-start gap between turns, the size of the view | real token counts, the burst pattern (decides the 1 hour lifetime), where his seconds go | $0 extra | none |
| 7 | After stage 1 is installed: the same phone timings, plus time from end of speech to the bot's first reaction | the ROUTE target: reaction within one second | $0 extra | none |

Total cap for steps 1 to 5: $5.50, inside his test key's cap (decision §73: live evals stay inside it).

## What could not be confirmed
- Real per-user token counts and burst gaps: every per-user number above rests on the eval's fake views and an
  assumed burst pattern. Step 6 replaces them.
- The 70/73 runs' token counts (not in the repo).
- Hosting prices and limits (Cloudflare, Deno, Vercel, Fly, VPS): from memory; developers.cloudflare.com is blocked
  in this session's network.
- Turkish in Apple Intelligence: support.apple.com is blocked here.
- Anthropic's API data retention period and its terms on keys inside client apps.
- DeviceCheck two-bit details; the Apple Developer Program fee.
- How much earlier the first tool name arrives when streamed: not measured yet (step 4).

## Sources (read 2026-12-09)
- Claude pricing: https://platform.claude.com/docs/en/about-claude/pricing
- Rate limits, spend caps, workspace limits: https://platform.claude.com/docs/en/api/rate-limits
- Prompt caching: https://platform.claude.com/docs/en/build-with-claude/prompt-caching
- Streaming events: https://platform.claude.com/docs/en/build-with-claude/streaming
- Thinking (`between_tools` on Sonnet 5.5, `disabled` on Haiku 5.5): https://platform.claude.com/docs/en/build-with-claude/thinking
- The `claude-api` skill (cached 2026-11-03): model ids, caching economics, pre-warming rules, eager input streaming
- Apple Foundation Models: https://developer.apple.com/documentation/foundationmodels ,
  .../managing-the-context-window , .../adding-server-side-intelligence-with-private-cloud-compute ,
  .../supporting-languages-and-locales-with-foundation-models , .../expanding-generation-with-tool-calling
- App Attest: https://developer.apple.com/documentation/devicecheck/establishing-your-app-s-integrity
