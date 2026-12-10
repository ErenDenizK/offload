# OffloadKit

The app's logic without UI: the agent (a Claude tool loop), the `Session` state machine, the offline queue,
usage log, snapshot store and the home/pop derivations. Pure Swift on top of OffloadCore; every network call
goes through an injected `Transport`, so all of it is tested on Linux with scripted Messages API answers
(`swift test`). What changed from the two-path kit, and what the app must change: `AGENT_MIGRATION.md`.

## One agent with tools that act (decision log §54)

- **`Agent`** takes every utterance. Tools (data: `Sources/OffloadKit/Prompts/agent_tools.json`): `add`, `edit`,
  `move`, `close` (with `amount`: part of a work), `close_work`, `drop`, `restore`, `not_today`; `view`, `thing`
  (read); `propose`, `ask`, `say` (end the turn); `apply` (a spoken yes to the draft on screen), `undo`.
- **Guarantees live inside the tools.** Each acting tool decodes its input with the core's strict decoder (no
  grammar mode), dry-runs it (`Simulator`), and either applies it to the turn's working copy, or returns
  `needs_consent` with a draft id when the effect touches things he did not name, or returns a typed error with a
  plain reason and close matches (`unknown_id`, `similar_exists`, `not_on_today`, `date_unclear`, `bad_input`, ...).
  Dates: his words (`when_said`, `deadline_said`) are read by the code's resolver and win; the model's value is used
  only when the resolver does not know the words.
- **A turn ends** with `say`, `ask` or `propose`, accepted only if every other call of the same message went
  through; otherwise the results go back and the agent corrects itself. A clean capture is one request. A line that
  breaks the hard voice limits (`Voice`) goes back to be rewritten; it is never swapped for a template.
- **The Session applies the turn** as one batch under the held id: idempotent, one "Geri al" for the whole turn,
  and `Session.lastChanges` lists every thing it changed.
- **One conversation with memory** (`Conversation`): his words, the tool calls and results, the replies. The view
  is sent as he sees his screen (`AgentView`), with why each thing is on today, and again only when his things changed.
- **Models:** `ModelConfig.testing` (Sonnet 5.5, effort medium) is the default; `ModelConfig.haiku` runs the same loop.
  At most 8 requests per turn, then one last request without tools; 90 s per request.

A card's "Evet" applies its draft as one step (`utterance` = the draft id), so it is idempotent and undone by one
undo; if his things changed since the dry run, the draft is simulated again and applies only if the effect is the
same, else the card updates. "Hayır" changes nothing.

**Quiet opening line** (`Offers.first`): code only, from the plan's facts, at most one offer, once per
day: a deadline whose work does not fit, a day that does not fit (with a ready move), a date that passed
while he was away.

## Prompts and caching

Prompts are data files (`Prompts/agent_system.txt`, `agent_tools.json`), each with a version id that is not sent
and goes into every trace record and scorecard (`PromptVersions.agent`). Bump it with every prompt change. Caching
follows platform.claude.com/docs/en/build-with-claude/prompt-caching: a breakpoint on the system block caches tools
and system; top-level `cache_control` caches the growing conversation; everything that changes per turn (now, the
view, his words) is in the messages.

## Developer log

`Agent.developerLog` (per request: full request and response bodies) and `Agent.turnLog` (per turn: one
self-contained `TurnBundle`) are off unless set. Headers are never passed. Both carry his words: device only.

## Trace (on the device only)

`Session.trace` (`Trace.swift`) keeps one record per utterance: time, utterance id, prompt versions,
language guess, op kinds and counts, tool calls, tool error codes, proposal shown/accepted/declined, an undo within
2 minutes (the wrong-intent signal), latency and tokens per call, cost estimate, error state. No words by
default: only their length and a salted hash (the salt is per install). `setTraceStoresText(true)` is the
owner's debug switch (turning it off erases stored words). It is a ring (500 records, 512 KB), saved
inside the snapshot file, never sent anywhere. `Session.traceReport` (`TraceReport.make`, pure) gives
counts and rates per day, the share of turns that changed nothing, rejection rate and top reasons, undo rate, p50/p95 latency,
tokens and cost; `.json` is the export.

**App hooks to add (Mac side):** a Settings row that shows `model.session.traceReport` (counts, rates,
latency, cost) with a share button for `traceReport.json`, and a debug toggle that calls
`session.setTraceStoresText(_:)` through a small `AppModel` method (the session is `private(set)` there).

## Evals

`Evals/cases.jsonl`, one case per line: starting things (fake data), steps in order (`say` with the expected `end`
and `changes`, or a `tap`: yes, no, undo, answer:...), the model's scripted answers for an offline run, and
expectations on the end state (`things` matched by title with count, state, day, part, time, deadline, kind, area;
`added`; `unchanged`; or `reference` operations whose effect is the expected change). l01–l28 are modelled on the
live failures (dictations 49, 51, 59) with fake things and paraphrased sentences; the rest are the earlier capture
and question cases, converted. k01–k12 are the bot's memory about him (decision log §90): each carries
`"memory": true` (the case runs with `AgentConfig.memory` on, as `"reminders": true` does for reminders), may start
with kept facts (`"knows"`: id, kind, text), and may expect facts at the end (`expect.knows` matched by text with
count and kind; `kept`, the change in their number; `knows_unchanged`) and parts of the bot's lines (`says`,
`says_not`). `--memory` runs every case with the memory on. o01–o08 are things said in order (decision log §93):
each carries `"relations": true` (`AgentConfig.relations`), a starting thing may name the thing it comes after
(`"after"`: an id), and an expected thing may say what it comes after (`"after"`: a part of that thing's title, or
`"none"`). `--relations` runs every case with it on. Each case runs through the real `Session` and `Agent`.
From `ios/OffloadKit`:

    swift run Evals                                   # scripted answers, no network (as in CI)
    ANTHROPIC_API_KEY=sk-... swift run Evals --live   # the real API; the key is read from the environment only
    swift run Evals --live --model haiku --runs 3     # the same suite on Haiku; a case passes only 3 of 3
    swift run Evals --json card.json                  # also write the scorecard as JSON
    swift run Evals --replay bundle.json --model haiku  # run one logged turn again; exit 0 if the end state matches

The card has the pass rate, per-case pass counts, turn latency p50/p95, tokens, cost at the model's prices and
requests per turn. The scripted run tests the harness and the tools, not the model: no prompt change without a
live card before and after. The key is never printed, logged or written.

## Not in this stage

Notifications, durable memory (`remember`), voice replies (not wanted at all).
