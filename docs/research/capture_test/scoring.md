# Capture test: scoring

Run each case's `transcript` (with `now`, default "Cumartesi 28 Kasım 2026, 12:40", and `existing`) through `prompt.md`. Compare the returned JSON with `expected`. Fields left out of an operation count as null. Match operations by meaning, not by string: a create matches an expected create if its `span` overlaps and the title names the same thing.

## Per case, count

| Counter | Meaning |
|---|---|
| correct | operations that match an expected one in op type and target (create: same thing; others: same id) |
| missed | expected operations with no match. Any missed create/complete/drop/move/progress/skip is a lost thing |
| invented | returned operations with no expected match (a create from filler, a duplicate create, an unwanted ask, a complete or drop of the wrong id) |
| wrong kind | matched create whose `kind` differs. Only thing vs timed_thing vs appointment vs routine counts |
| wrong date/time | matched operation whose `due`, `day`, `time`, `repeat` or `date` differs from expected, including a date or time that was invented or left out |
| wrong measure | `measure` or `steps` differs, or hours/steps were added that were not said (also counts as invented detail) |
| title | 2 = short, natural Turkish, English words kept, as the expected title or equivalent; 1 = correct but long, stiff or with details that belong in `note`; 0 = wrong, English-only, or a sentence |
| ask | ok = ask used and expected, or not used and not expected; bad = ask where the plan did not depend on it, or a missing ask where a wrong guess would corrupt state (cases c16, c22) |
| say | pass or fail. Fail if it has praise ("harika", "aferin"), an exclamation mark, an emoji, guilt, more than one sentence, or claims something not done. Pass if one short Turkish sentence |

`group`, `place`, `note` are not scored per case. Look at them by hand and report as a side note.
Wrong date/time on `c04` accepts both 2026-12-01 and 2026-12-08 until the "haftaya salı" question is decided.

## Per case result

A case is **clean** if missed = 0, invented = 0, wrong kind = 0, wrong date/time = 0, ask ok, say pass.
A case **loses a thing** if missed > 0.
A case **invents** if invented > 0.

## Overall

Run each case 3 times at temperature 0.3 and score every run. Report per case the worst run.

A result is **good enough for V1** if all of these hold:

1. No case loses a thing the user said (missed = 0 in all 24 cases; for c15 and c18 the "thing" is nothing, so a create there is an invention, not a loss).
2. At most 2 of 24 cases invent something.
3. Dates are right in at least 90% of dated operations. Dated operations are the matched operations with an expected `due`, `day`, `time`, `repeat` or `date`. Right means all of those fields equal.

Also report, not part of the bar:

- JSON validity rate (must parse every time; a parse failure counts as all expected operations missed).
- Wrong kind total and wrong measure total.
- Average title score.
- `say` failures.
- Ask misuse: list the cases.
- Cases by group: dates (c03 c04 c07 c14 c19), kinds (c07 c08 c09 c20), existing things (c10 c11 c12 c13 c16 c18 c19), no-op (c15 c18), ask (c16 c22).

Read every failing case by hand before changing the prompt. One prompt change per run, so the effect is clear.
