# OffloadKit

The app's logic without UI: the Claude client, the assistant's tool loop, the `Session` state machine,
the offline queue, usage log, snapshot store and the home/pop derivations. Pure Swift on top of
OffloadCore; every network call goes through an injected `Transport`, so all of it is tested on Linux
with canned Messages API answers (`swift test`: 110 tests, 186 cases).

## Two paths, one model by default

- **Fast path** (`Interpreter`): one structured-output request per utterance. The answer is
  `{"route", "why", "ops"}` (`FastSchema` = the core's operations schema plus `route` and `why`).
  `route: place` applies the ops; `route: assistant` drops them.
- **Assistant** (`Assistant`, `Conversation`): a tool loop over the same held words. Tools (data:
  `Sources/OffloadKit/Prompts/assistant_tools.json`): `view`, `thing`, `simulate`, `propose`, `ask`,
  `reply`, `apply`, `undo`. The model never writes state: `simulate` dry-runs through the core
  (`Simulator`), only clean drafts get an id, `propose`/`ask`/`reply` end the turn, and `apply`/`undo` are
  gated (only the draft on screen, only after his next words, only on the same state). Validator errors
  go back as `is_error` tool results; ids not shown in a view are refused before the reducer. Limits:
  5 requests and 3 simulations per turn, two sentences, one question.
- **Models** live in `ModelConfig`, one per path; both default to `claude-haiku-5-5` at effort `low`
  (the owner's choice for speed and cost); `ModelConfig.Model.sonnet` is there for a comparison.
- **Flow chosen:** the fast call decides the route, and an `assistant` route starts the tool loop with
  the same words (one more call to the same model). A single tool call for everything would have
  replaced the tested structured-output fast path and its 24 capture cases; keeping the two calls
  is simpler, and only questions and plans pay for the second call.

## Rules decided by state and effect, never by phrases

1. **Continuity:** while a proposal or assistant turn is open, within 2 minutes of the assistant's last
   turn, or right after an undo, his next words go straight to the assistant.
2. **Effect gate:** a fast-path batch whose dry run changes things he did not name (another work
   re-planned, hours that no longer fit, a new overlap) becomes a proposal card instead of applying.

A card's "Evet" applies its draft as one utterance (`utterance` = the draft id or the held id), so it is
idempotent and undone by one undo; if his things changed since the dry run, the draft is simulated again
and applies only if the effect is the same, else the card updates. "Hayır" changes nothing.

**Quiet opening line** (`Offers.first`): code only, from the plan's facts, at most one offer, once per
day: a deadline whose work does not fit, a day that does not fit (with a ready move), a date that passed
while he was away.

## Prompts and caching

Prompts are data files (`Prompts/fast_system.txt`, `assistant_system.txt`, `assistant_tools.json`),
snapshot-tested with the request bytes (`Fixtures/request_snapshot.json`,
`assistant_request_snapshot.json`; rerun with `OFFLOAD_RECORD=1` after reviewing a change). Caching
follows platform.claude.com/docs/en/build-with-claude/prompt-caching: a breakpoint on the system block
caches tools and system; top-level `cache_control` caches the growing conversation. Strict tools: every
parameter is required, because the API allows at most 24 optional parameters across all strict schemas
of a request; `simulate` carries the operations schema (23 optional) and is not strict, so its input is
checked by the core's strict decoder.

## Cost (estimates, to measure with `UsageLog`)

Haiku 5.5 for both paths: a capture is about $0.0003; an assistant exchange (1–2 requests, cached tools
and system) about $0.001–0.002. A heavy day (60 captures, 10 exchanges) is about $0.04.

## Trace (on the device only)

`Session.trace` (`Trace.swift`) keeps one record per utterance: time, utterance id, prompt versions,
language guess, route, op kinds and counts, rejection reason codes, date outcomes (resolved, ambiguous,
unknown, model fallback, words-vs-value disagreement), proposal shown/accepted/declined, an undo within
2 minutes (the wrong-intent signal), latency and tokens per call, cost estimate, error state. No words by
default: only their length and a salted hash (the salt is per install). `setTraceStoresText(true)` is the
owner's debug switch (turning it off erases stored words). It is a ring (500 records, 512 KB), saved
inside the snapshot file, never sent anywhere. `Session.traceReport` (`TraceReport.make`, pure) gives
counts and rates per day, routing share, rejection rate and top reasons, undo rate, p50/p95 latency,
tokens and cost; `.json` is the export.

**App hooks to add (Mac side):** a Settings row that shows `model.session.traceReport` (counts, rates,
latency, cost) with a share button for `traceReport.json`, and a debug toggle that calls
`session.setTraceStoresText(_:)` through a small `AppModel` method (the session is `private(set)` there).

## Evals

`Evals/cases.jsonl`: the 24 capture cases (c01–c24) plus 22 new ones (n01–n12 mixed TR/EN dates,
a01–a08 the assistant path, p01–p02 a picked day on a work; fake content only). Each case: words, now, starting things, the expected
route, a reference answer (placed cases) or the expected end (assistant cases), and canned answers.
The scorecard lists per case pass/fail on the facts, route, dates matched, latency and tokens, then the
totals and the prompt versions. From `ios/OffloadKit`:

    swift run Evals                                  # canned answers, no network (as in CI)
    ANTHROPIC_API_KEY=sk-... swift run Evals --live  # the real API; the key is read from the environment only
    swift run Evals --json card.json                 # also write the scorecard as JSON

The key is never printed, logged or written. The canned scorecard is pinned in
`Tests/OffloadKitTests/Fixtures/eval_scorecard.txt` (45/46: c22 is the known Haiku miss).

## Prompt versions

Each prompt file starts with its version id (`version: fast-2026-11-29.3`, the `version` key of
`assistant_tools.json`); it is not sent to the model, and it goes into every trace record and scorecard
(`PromptVersions`). Bump it with every prompt change, so before and after can be compared.

## Not in this stage

Notifications, durable memory (`remember`), voice replies (not wanted at all).
