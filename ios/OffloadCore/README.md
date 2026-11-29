# OffloadCore

The pure-Swift core of Offload. Foundation only, no UI and no Apple-only frameworks, so it builds and tests on Linux and on iOS unchanged.

## What is in

- `Model.swift`: things (open / done / dropped, never "overdue"), works with one counter and daily shares, fixed entries, and a versioned stored state with a migration hook (`migrate`, v1 → v1 is the identity; a newer version is refused, never guessed).
- `Op.swift`, `JSONValue.swift`: the closed op set and a strict, total decoder. It uses its own JSON parser (Foundation's traps on some bad bytes on Linux), which refuses invalid UTF-8, nesting deeper than 32, input over 1 MB and duplicate keys. Every failure is a typed `DecodeError`. The schema is `Schema/operations.schema.json`.
- `Reducer.swift`: `(state, [op], now) → Outcome`. It returns typed `OpError`s, an `Undo` for each applied op and `questions` about dates. Every change re-plans all works. A batch with an `utterance` id is applied only once, so a retried offline answer changes nothing.
- `DateWords.swift` + `Dates.swift`: one date table per language (`tr`, `en` and `mixed`, Turkish with English words in one phrase), read by one generic `TableDateResolver` behind the `DateResolver` protocol. Words are folded to ASCII, so "carsamba" equals "çarşamba". Ambiguous phrases return candidates.
- `Planner.swift`, `DaySummary.swift`, `Views.swift`: share spreading within capacity, the day line, the header's 22:00–04:00 window (`DayView.headerDay`), and derived groups, waiting, deadlines and history.

## Date fields: words, a value, or both

`add` and `move` take `when_said`, and `add` and `edit` take `deadline_said`, next to the absolute `day` / `time` / `deadline`.
1. **Resolved by the table:** the code's result is used, even when the model sent a different date.
2. **Ambiguous** ("haftaya salı" on a Saturday): a `DateQuestion` with the candidates. The field is left out, and the rest of the batch applies.
3. **Words in no table** (including a repetition such as "her salı"): the model's value is used if it is plausible (today to one year ahead). Otherwise there is a question with no candidates for that field only.
An op that means nothing without its date (a move, a fixed entry) is skipped and asked about, never guessed.
**When words and value disagree, code wins.** The model copies dates well but does calendar arithmetic poorly (week starts, "haftaya", month ends, leap days). The table is deterministic and tested, and the model's value is the fallback for words the table does not know.

## Deliberately out

UI, speech, network, persistence (SwiftData), notifications, sound and haptics.

## Run

    export PATH=/opt/swift/usr/bin:$PATH
    swift build && swift test

The capture tests read `docs/research/capture_test/*.jsonl`; `HaikuAdapter.swift` translates the older answer format. The fuzz tests (`FuzzTests.swift`) use a seeded generator: up to 200 random ops on random states, checking every invariant and an exact undo after each step, plus random and mutated JSON.

## Open questions answered by assumption

- ASSUMED: "haftaya salı" or "next Tuesday" on a Saturday gives both Dec 1 and Dec 8, so the session asks (c04).
- ASSUMED: a bare hour 1–6 is p.m. ("dörtte" = 16:00); 7–11 with no part of day or am/pm gives both. A two-digit "10:30" is 24-hour time.
- ASSUMED: a part of day already over today means tomorrow. "tonight" is the evening; "midnight" and "gece yarısı" are 23:59.
- ASSUMED: "next week" as a deadline is that Sunday; as a day it needs the model's value inside that week.
- ASSUMED: the English abbreviations "sat" and "sun" are left out (in Turkish, "sat" means sell).
- ASSUMED: work runs 08:00–23:00, at most 6 hours a day. A timed entry is 60 min unless said. Gaps under 30 min are not named.
- ASSUMED: limits are 1,000 hours, 50 steps, 500 characters per text, dates within ten years, and a plan window of 120 days.
- ASSUMED: shares move in half hours. Any effort said for today closes today's share. "Geri aç" keeps effort beyond the share. "Hepsi bitti" logs nothing extra. Doing the whole amount closes the work.
- ASSUMED: "bugün değil" on a small thing moves it to tomorrow. A work with no deadline is not spread, and a work never gets a day.
- ASSUMED: when a plan does not fit, nothing goes over a day's capacity. The rest is `Work.unplaced` (a plain amount, never a "behind" state). Time passing alone does not re-plan; the app settles on open.
- ASSUMED: undoing an utterance also forgets its id, so the state is exactly as before. Utterance ids are kept without limit for now.
- ASSUMED: steps have no hour capacity. A missing area becomes `myself`. "Waiting" means Bekleyenler. Fixed entries cover appointments, classes and weekly routines; skipping one occurrence (c19) has no op yet.
- ASSUMED: a full day is more than six things, or shares above the free hours. A group needs two open things. Ids are "n1", "n2", ...
