# OffloadKit

The app's logic without UI: the Claude client, the assistant's tool loop, the `Session` state machine,
the offline queue, usage log, snapshot store and the home/pop derivations. Pure Swift on top of
OffloadCore; every network call goes through an injected `Transport`, so all of it is tested on Linux
with canned Messages API answers (`swift test`: 96 tests, 169 cases).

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

## Not in this stage

Notifications, durable memory (`remember`), voice replies (not wanted at all).
