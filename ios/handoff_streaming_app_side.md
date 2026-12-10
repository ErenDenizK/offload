# Streaming, relay and the held reaction: the app side (handoff, 2026-12-09)

For the Mac session that owns `ios/Offload`. The study is `docs/research/key_cost_speed_2026-12-09.md`
(sections 1 to 3; route rows A3, F1, F2). The kit side is done and tested on Linux. Nothing here changes
behaviour until a flag is turned on: the app compiles and runs as before with no edit. Feeling to keep:
the moment he stops talking, the bot has heard him and is holding it; when it knows what it is about to
do, it shows that, calmly, and nothing lands until the turn is whole.

## 1. What changed in the kit

| Change | Default | Where |
|---|---|---|
| `max_tokens` 4000 (was 16000); thinking counts toward it | on | `ModelConfig.Model.maxTokens` |
| `AgentConfig.connection: Connection` (`.direct` or `.relay(baseURL:)`) | `.direct` | `Agent.swift`, contract in `OffloadKit/RELAY_CONTRACT.md` |
| `AgentConfig.streaming: Bool` | `false` | `Agent.swift`, `Stream.swift` |
| `Agent.firstToolSeen: (@Sendable (ToolSeen) -> Void)?` | nil | `Agent.swift` |
| `Transport.stream(_:)` with a default (the whole body as one piece) | | `Wire.swift` |
| `DeveloperLogEntry.firstEventMs`, `.firstToolMs` (nil unless streamed) | | `Agent.swift` |
| Evals `--stream` and `--max-usd <dollars>` | | `Sources/Evals/main.swift` |

```swift
public enum Connection: Hashable, Sendable { case direct; case relay(baseURL: URL) }
public struct ToolSeen: Hashable, Sendable { public var turn: String; public var name: String; public var round: Int }
public struct HTTPStream: Sendable { public var status: Int; public var headers: [String: String]; public var chunks: AsyncThrowingStream<Data, any Error> }
```

No public name was renamed or removed, and no enum the app switches over gained a case.

## 2. Stage 0: the reaction with no model (A3)

Nothing new in the kit: the Session already gives it. On `.finish(words)` (and `.answer`) the phase
becomes `.thinking(words:)` in the same call, and the words are already in `session.queue.waiting`
before any request (test `happyPathIdleListeningThinkingPlacingIdle`). So the stage can react at once:

- On the transition into `.thinking`: the bot's small "heard it" gesture and the held mark ("bende") on
  his words. No sound beyond what exists, no text.
- Empty words go to `.idle` with `line == .nothingHeard`: no reaction.
- The held mark stays until the phase leaves `.thinking` (placing, assistant, proposal, held, not
  placed). A `.held` phase keeps the mark as it is today.

Target: under 300 ms from end of speech to the first visible reaction.

## 3. Stage 1: streaming (off until verified live)

Turn it on behind a developer toggle only (Settings, Tanılama), default off:

```swift
var config = AgentConfig(language: language)
config.streaming = UserDefaults.standard.bool(forKey: "devStreaming")
```

What the kit then does: the request carries `"stream": true`; the events are read as they arrive; the
moment the turn's first `tool_use` block starts, `agent.firstToolSeen` is called once with its name;
the answer is rebuilt to exactly the message a non-streamed request returns and the turn goes on as
today. The turn is still applied once, at its end, as one undoable step. A stream that errs, drops or
is cancelled is the same failure kind as today (`overloaded`, `offline`, `timeout` and so on), and
nothing of it is applied.

What the app must add:

1. **`RecordingTransport.stream(_:)`.** Today it implements only `send`, so with streaming on it gets the
   protocol's default (correct, but the whole body at the end: no early name). Forward to
   `base.stream(request)`, keep the hard deadline (a task that finishes the stream with
   `TransportError.timeout` after `request.timeout + margin`), and record the facts from the stream's
   status; token counts are in the developer log's request entry (the rebuilt answer is its
   `responseBody`).
2. **The callback.** Set it once where `developerLog` and `turnLog` are set:
   ```swift
   agent.firstToolSeen = { seen in Task { @MainActor in self.toolSeen(seen) } }
   ```
   It runs on the turn's task, not the main actor. In `toolSeen`, ignore it unless
   `session.assistInFlight?.utterance == seen.turn` (a turn from before an erase must not move the bot),
   and unless the phase is still `.thinking`. It changes presentation only, never the Session.
3. **What the bot does by name** (study section 2): `add`, `move`, `edit`, `close`, `close_work`,
   `drop`, `restore`, `not_today`: a placing gesture; `view`, `thing`: a looking gesture; `ask`: a
   question face; `propose`: a draft forming; `say`: speaking; `undo`, `apply`: nothing new (keep
   thinking). One gesture per turn; the end of the turn then plays exactly as today.
4. **A failure after the name.** The turn can still fail (held) after the bot reacted: the held state
   simply replaces the gesture. Never show a preview of the thing in stage 1.
5. **`CannedTransport`** keeps working unchanged (the default `stream` returns its whole JSON, read as
   today; the name is then told only at the end). To see the gesture on the simulator, give it a
   `stream` that returns its rounds as events (the test helper `events(_:)` in
   `OffloadKitTests/StreamTests.swift` shows the exact event text).
6. **Build check.** `URLSessionTransport.stream` uses `URLSession.bytes(for:)` and is compiled only on
   Apple platforms; Linux could not compile it. Build it first. If Swift 6 complains that
   `URLSession.AsyncBytes` is captured by the reading task, move the `bytes(for:)` call inside that
   task and keep everything else.

## 4. Relay (F1): only a toggle for now

`config.connection = .relay(baseURL: URL(string: "<relay url>")!)` sends the same body to the relay with
the install token in `offload-install-token` and no key. The `key:` argument of `agent.turn` and
`agent.check` is then the install token. The relay does not exist yet: leave this off until it does;
when it does, a developer toggle plus a separate Keychain item for the token is enough. Error answers
from the relay map to the failure kinds the app already shows (table in `RELAY_CONTRACT.md`).

## 5. How to measure on the device

The developer log already writes, per request, `<turn>-rN.request.json` with the `DeveloperLogEntry`. Its
new fields: `firstEventMs` (sending to the first event) and `firstToolMs` (sending to the turn's first
tool name; only on the request that brought it), beside `latencyMs` (sending to the end). Existing
events: `event-speech-end` (`sinceLastWordMs`) and `event-turn-shown` (`sinceLastWordMs`,
`sinceSpeechEndMs`, `sinceSentMs`). Add two (Debug, timestamps only, no words):

| Event | When | Values |
|---|---|---|
| `bot-react` | the stage 0 gesture starts | `sinceSpeechEndMs` |
| `first-tool` | `toolSeen` accepted a name | `sinceSpeechEndMs`, `sinceSentMs`, `round` |

From these: end of speech to first reaction (stage 0, target under 300 ms), end of speech to the
first tool gesture (stage 1), and end of speech to the turn shown, for the same turns. Run a normal
day with streaming off, then one with it on; compare `turn-shown.sinceSpeechEndMs` too (streaming
should not make the whole turn slower).

## 6. Live evals: streaming off and on (cap 1.5 dollars in all)

From `ios/OffloadKit`, with the test key in the environment only. Sonnet medium, the current prompt,
one run of every case each (about 0.37 dollars each at the 2026-12-06 prices). `--max-usd` starts no
further run once the run's own cost has reached it, so each command can pass its cap by one case at
most; 0.70 each keeps the pair under 1.5.

```sh
ANTHROPIC_API_KEY=... swift run Evals --live --runs 1 --max-usd 0.70 \
  --json ../reports/evals_<date>/sonnet_medium_plain.json
ANTHROPIC_API_KEY=... swift run Evals --live --runs 1 --max-usd 0.70 --stream \
  --json ../reports/evals_<date>/sonnet_medium_stream.json
```

The streamed card prints one more line: `streamed: first event p50 .. p95 .. ms · first tool name
p50 .. p95 .. ms · request total p50 .. p95 .. ms`, and the JSON has `firstEvent`, `firstTool` and
`request`. Check, in this order: the pass count is the same in both (streaming must not change a
result: the turn is assembled to the same message); no `failure:offline` or `failure:truncated` in the
streamed run that the plain one lacks; then how much earlier the first tool name comes than the
request's end. If a card says `stopped at the spend cap`, the cases marked skip did not run; do not
rerun past the cap without the owner's word. The harness runs the two one after the other, not
interleaved, so a few minutes of API weather sit between them.

## 7. Not confirmed (marked in code)

- The field name of `signature_delta` (assumed `signature`); the assembler adds every string field a
  delta carries to the block's field of the same name, so it holds whatever the name is, as long as
  it matches the block's field. The equality test uses this assumption.
- Whether a relay host forwards a streamed body unbuffered (in `RELAY_CONTRACT.md`).

## Rung d: sending early (2026-12-10, decision log 83)

The feeling: he stops speaking and the thing is placed; the pause that checks whether he has finished is not
added on top of the model's time.

Today the app waits 1800 ms of silence (3000 ms under four words or with a volatile result) and only then
sends. The silence windows do NOT change: he is never cut off sooner. What changes is that the request
leaves earlier and is thrown away if he goes on.

Kit (done, 176 tests):
- `Session.preview(_ words:, at:) -> AssistCall?`: the turn `.finish(words)` would start now, without
  starting it. The session does not change. nil when `.finish` would not start a turn.
- `AssistCall.isAnswered(by early:) -> Bool`: the real call asks exactly what the early one asked.

App (Mac):
1. While listening by voice, when his last partial is 700 ms old, the result is settled and there are four
   or more words: `let early = session.preview(words, at: now)`; run `agent.turn(early, key:)` in a task and
   keep (early, task). Do not hand anything to the session.
2. A new partial with different words: cancel the task, drop it. Same words again: keep it.
3. When the silence window ends and `.finish` produces `.assist(call)`: if `call.isAnswered(by: early)`,
   await the early task and send `.assisted(token: call.token, result)`; otherwise run the call as today.
   A failed early result is not reused: run the call again.
4. Leaving the stage, switching to typing, an interruption, erase: cancel and drop.
5. The stage shows nothing new while the early request runs; the nod still comes at `.finish`.
6. Devlog counts only: early-sent, early-used, early-dropped, and the time from `.finish` to placed.

Not in this step: an early request for the short-sentence window, any change to the windows, streaming.
Cost: a dropped request is paid for (about 0.0004 dollars on Haiku); the relay's daily caps count it.
Tests: one UI test with the fake voice where he pauses 1 s mid-sentence and goes on (one thing placed,
with the whole sentence), and one where he stops (placed; the debug probe shows early-used 1).

## Rung e: a warm cache (2026-12-10, decision log 91)

The feeling: after an hour away he speaks, and the bot is as quick as in the middle of a talk. He never sees
or hears a warm-up; nothing on the stage changes for it.

What is known. Every request starts with the same tools and system prompt (about 5,300 tokens by a character
count; 6,600 with memory and reminders on), marked for the prompt cache. Haiku 5.5 caches a prefix from 512
tokens up, so it is cached today; the cache lives five minutes from the start of the last request that used
it. In a talk every request reads it. After a pause of more than five minutes the first request writes it
again, and that request is the one he waits for. A warm-up moves the writing to the moment the mic opens.
What is NOT known: how much later the first event comes on a cold cache. The 1.0 s first-event figure was
measured back to back, on a warm cache. The gain is measured in step 4 before the flag goes on anywhere.

Kit (done, off by default):
- `AgentConfig.warmCache = false`. Off: nothing is sent and the real requests are unchanged; on, they are
  the same bytes too.
- `agent.warm(key:) async -> Warmed`: `.skipped` (flag off, no key, or this prefix was sent in the last four
  minutes by a warm-up or a real request), `.sent(Usage)`, `.failed(InterpretFailure)`. One request with
  `max_tokens: 0`: no answer, no output tokens. It takes no Session and no conversation. `key` is the same
  credential as for `agent.turn`; it goes over the direct connection or the relay like a turn.
- `Session.Event.warmed(Usage)`: adds the warm-up's cost to the usage meter and returns `.persist`. Nothing
  else in the Session changes.
- `Agent.warmInterval` (240 s) is kept in the process (`CacheWarmth.shared`), so any Agent value the app
  makes sees it. After a relaunch the first mic-open warms once more; that is at worst one cheap cache read.

App (Mac):
1. A developer toggle only (Settings, Tanılama), default off: `config.warmCache = UserDefaults.standard.bool(forKey: "devWarmCache")`.
2. When the mic opens by voice (where `.startListening(voice: true)` is sent; not for typing, not for a
   ready answer's tap), start and forget:
   ```swift
   Task { [agent, key] in
       let w = await agent.warm(key: key)
       await MainActor.run { self.warmed(w) }
   }
   ```
   Never await it before listening starts, never cancel a turn for it, never show its failure.
3. In `warmed`: on `.sent(let u)` send `session.handle(.warmed(u), at: Date())` and run the effects as for
   any event (it is one `.persist`), then note the turn that follows (step 4). On `.failed` and `.skipped`
   only count.
4. Devlog, counts and numbers only, no words:

   | Event | When | Values |
   |---|---|---|
   | `warm-sent` | `.sent` | `ms` (call to answer), `cacheWrite`, `cacheRead` (from its usage) |
   | `warm-failed` | `.failed` | none |
   | `warm-skipped` | `.skipped` while the flag is on | none |
   | `warm-then-turn` | the first request of the next turn ended | `cacheRead`, `cacheWrite` of that request (`result.usage.first`), `sinceWarmMs` |

   What to read from them: after a `warm-sent` with `cacheWrite` > 0 (the cache was cold and the warm-up
   wrote it), the next `warm-then-turn` must show `cacheRead` of about the same size and `cacheWrite` small.
   If `cacheRead` is 0 there, the warm-up is not reaching the real request's prefix: turn the flag off and
   report the two request bodies from the developer log.
5. Rung d's early request needs no change: it is a real request, and the kit notes it by itself.

How to measure the gain live (the eval tool, from `ios/OffloadKit`, test key in the environment only). The
cases must start on a cold cache, so each run waits out the five minutes first: six cases take half an hour
per command and cost under a cent. Nothing else may use the same key meanwhile (the phone, another run):
any request with this prompt warms the cache for everybody on the key.

```sh
ANTHROPIC_API_KEY=... swift run Evals --live --runs 1 --stream --cold-gap 310 --only <six plain cases> \
  --json ../reports/evals_<date>/haiku_cold.json
ANTHROPIC_API_KEY=... swift run Evals --live --runs 1 --stream --cold-gap 310 --warm --only <the same six> \
  --json ../reports/evals_<date>/haiku_cold_warmed.json
```

Each card prints `first request of each run: first event p50 .. p95 .. ms (n) · found the cache cold k of n`,
and with `--warm` a line `warm-ups: sent .. failed .. skipped .. · cache written .. read .. tokens · cost`.
Read, in this order:
1. Without `--warm`: "found the cache cold 6 of 6". If not, something else kept the cache warm; the run says
   nothing.
2. With `--warm`: `sent 6 failed 0`, cache written about 5,300 tokens per warm-up, and "found the cache cold
   0 of 6". A failed warm-up with status 400 means the API refused the `max_tokens: 0` body as built: stop
   and report the error text.
3. The gain is the difference between the two first-event p50s. Compare it with a plain back-to-back
   `--stream` run of the same six (the warm floor, about 1.0 s). Under about 150 ms the flag stays off, as
   streaming did.
4. Pass counts equal in all three.

Cost for a normal day (Haiku 5.5: cache write 0.125, cache read 0.01 dollars per million tokens): a warm-up
on a cold cache costs about 0.0007 dollars, but his first request then reads instead of writing, so the pair
costs about 0.00005 more than the cold request alone would have. Twenty sittings a day: about 0.001 dollars
more; with two mic-opens a day that lead to no words (a write nobody reads), about 0.0025 a day, under ten
cents a month. Through the relay each warm-up is one of the tester's 150 daily requests.

Not confirmed (measure before the flag goes on): the first-event gain itself; that the API accepts the body
with this prompt's tools and the pinned API version; that the real request (which also carries the top-level
automatic `cache_control`) reads the entry the warm-up wrote at the system block; how long a warm-up takes
(it must be back before his words are sent: 0.7 s after his last word with rung d); the same through a
deployed relay.
