# OffloadCore

The pure-Swift core of Offload (step 3 of `docs/research/tech_ai_dictation.md`). Foundation only,
no UI, no Apple-only frameworks: it builds and tests on Linux and later on iOS unchanged.

## What is in

- `Model.swift`: `Thing` (open / done / dropped; never "overdue"), `Work` with one counter
  (hours or steps) and daily `Share`s, areas, fixed entries (`kind: fixed`, they pass).
- `Op.swift`, `JSONValue.swift`: the closed operation set (`add`, `edit`, `close`, `close_part`,
  `not_today`, `move`, `drop`, `restore`, `close_work`, `say`, `unclear`) and a strict, total
  decoder: unknown fields, wrong types and bad values become a `DecodeError`, never a crash.
  Schema for the model: `Schema/operations.schema.json` (flat, since structured outputs take no `oneOf`).
- `Reducer.swift`: `(state, [op], now) → Outcome` with typed `OpError`s; bad ops are skipped,
  the rest apply; every applied op returns an `Undo`; `settle` re-plans all works.
- `TurkishDates.swift`: Turkish date and time words against an injected `Now`
  (`Calendar.offload` = Europe/Istanbul, week from Monday); ambiguity returns candidates.
  Also the 14-day table for the prompt.
- `Planner.swift`: spreads a work over days to its deadline within capacity; keeps the old plan
  where it fits, missing hours to the lightest day, extra hours off the farthest; deterministic.
- `DaySummary.swift`: day line entries in clock order, free gaps, light/full weight.
- `Views.swift`: derived groups, Bekleyenler, deadline strip, history, mark state, deadline facts.

## Deliberately out

UI, speech, network (the Claude call), persistence (SwiftData), notifications, sound and haptics.

## Run

    export PATH=/opt/swift/usr/bin:$PATH
    swift build && swift test

The capture tests read `docs/research/capture_test/*.jsonl` from the repo. The saved Haiku answers use
the older op format, so `Tests/OffloadCoreTests/HaikuAdapter.swift` translates them (create→add,
complete→close, move null→not_today, progress→close_part, ask→unclear; `place` goes into the note).

## Open questions answered by assumption

- ASSUMED: "haftaya salı" said on a Saturday returns both Dec 1 and Dec 8 (Eren's question, c04).
- ASSUMED: a bare hour 1–6 is afternoon ("dörtte" = 16:00); 7–11 with no part of day returns both.
- ASSUMED: a part of day already over today ("sabah" at 12:40) means tomorrow.
- ASSUMED: the day for work runs 08:00–23:00, at most 6 work hours a day, timed entries without a
  length take 60 min, gaps under 30 min are not named.
- ASSUMED: hours move in half hours; quarter hours are rejected.
- ASSUMED: any effort said for today ("bir saat baktım", "daha az yaptım") closes today's share and
  adds to what was done; the rest is re-planned.
- ASSUMED: "Geri aç" on a share keeps effort beyond the share logged; "Hepsi bitti" logs nothing extra.
- ASSUMED: doing the whole amount closes the work by itself.
- ASSUMED: "bugün değil" on a small thing moves it to tomorrow, keeping its time or part of day.
- ASSUMED: a work with no deadline is not spread; a work never gets a day, only a deadline.
- ASSUMED: steps have no hour capacity; one step a day, earliest days first.
- ASSUMED: a thing with no area gets `myself`; capture group hints equal to an area name set the area.
- ASSUMED: "waiting" is Bekleyenler (no day, deadline or measure), not "waiting on a person".
- ASSUMED: appointments, classes and weekly routines are things with `kind: fixed`; skipping one
  occurrence ("yarınki fizik iptal", c19) has no op yet, because routines in V1 are Eren's call.
- ASSUMED: a full day is more than six things on you, or today's shares above the free hours.
- ASSUMED: a group exists only while it has two or more open things.
- ASSUMED: untouched past shares stay as a record; `settle` re-plans from today and the app says
  the move in one line (the core does not word it).
- ASSUMED: new ids are "n1", "n2", ... from a counter in the state, so runs are reproducible.
