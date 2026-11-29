# Header voice: what the top of the home says, and by what system

Answers T24-04 ("sende / bende muhabbeti çok eski kaldı, yerine daha doğal
daha uygun bir duygu mantıksal sistem tasarlanmalı"). Replaces SPEC › Home 2
("Bugün beş şey sende." / "Yedi şey daha bende.").

Judged against his words: the top is a wide greeting and overview (M3-04)
that answers "is everything under control?" (design brief §5); no status
sentences, no counters, no praise (D4-11); "we do not like sentences as UI"
(D16-26); nothing about being behind (D16-26); the header never moves with
the load (D13-31); a deadline must be noticeable without red (EYE).

## The answer: "Sığıyor mu?" (does it fit?)

The header is two fixed lines: the date, and **one sentence about one day**.
The sentence says how the day feels, measured in time, never in count.
Control, for this user, is not "how many things"; it is "does the day hold
what is on it". The planner already knows that (load against free time), so
the sentence says the one thing a list cannot show at a glance.

**The day it talks about:** today; from 22:00 to 04:00, tomorrow.

**The rule (first match wins, one sentence only):**

1. A deadline falls on that day and is not closed → name the nearest one,
   with a part of day, never a clock time.
2. First open after two or more nights away → the bot speaks once, in first
   person, about holding.
3. Night, and things were left on today → the bot says it held them.
4. Two fixed entries overlap → say where in the day.
5. Otherwise, the weight of the day in time:
   - nothing on it → **açık**
   - load well under the free time → **hafif**
   - fits, with a clear heavy half → the shape in two halves
   - fits → **sığıyor**
   - more than six things or near the limit, but fits → **dolu, ama sığıyor**
   - does not fit → **sığmıyor** (the bot then offers one move, once, in its
     own bubble, as product logic 37 already says; the header never asks)

**Speaker.** By default the sentence has no speaker; it describes the day.
The bot speaks in first person ("tuttum") only when holding is itself the
news: after time away, and at night when things were carried. The promise
verb appears only when it is literally true, so it keeps its weight.

## The strings

Date line in every case: `Pazar, 29 Kasım` (always the real date).

| Situation | Sentence |
|---|---|
| Light day | Bugün hafif. |
| Full day | Dolu bir gün, ama sığıyor. |
| Empty day | Bugün açık. |
| Late night (things left today) | Kalanı yarına tuttum. |
| Late night (nothing left) | Yarın hafif. (tomorrow's weight word) |
| Return after days away | Yokken her şeyi tuttum. |
| Deadline tonight | Rapor bu akşam teslim. |
| Ordinary day | Hepsi bugüne sığıyor. |
| Ordinary, heavy evening | Sabah açık, akşam dolu. |
| Two entries overlap | Akşam bir çakışma var. |
| Over capacity | Bugüne hepsi sığmıyor. |

Every sentence fits one line (budget about 28 characters) so the block has
the same height on every day and nothing below it shifts.

## Numbers

None in the header except the date. No count of things, ever: counts live
where he accepted them, in stack titles ("Ev · 3"), where a group tells its
size. Weight is judged in hours (shares + fixed entries against free time),
so one four-hour share makes a "full" day and ten tiny errands may still be
"hafif". That is closer to how the day will actually feel.

## Relation to the day line

Header = how the day feels. Day line = when. The header may use parts of the
day (sabah, öğle, akşam, gece) but never a clock time and never an entry
title from the day line. A deadline title is allowed because deadlines are
not on the day line. When the day line opens into the rail, the header
stays as it is.

## Never said

- "sende / bende", "senin / benim", any split of ownership
- counts of things ("beş şey", "üç tane kaldı")
- clock times (the day line owns them)
- praise or verdicts on the user ("harika", "iyi gidiyorsun", "aferin")
- lateness or debt ("geride kaldın", "gecikmiş", "kaçırdın", "yetişmen lazım")
- orders or coaching ("başla", "odaklan", "hadi")
- history or streaks ("üç gündür", "bu hafta")
- greeting formulas ("Günaydın", "Merhaba Eren"): said every day, they say
  nothing by the twentieth; the bot's own motion is the greeting
- questions, exclamation marks, emoji, "görev"
- rotating synonyms for variety: the line is a status, stable like a clock

## Why not the others

- **Next thing only** repeats the first row and echoes the rejected
  single-next-step home (DL §15).
- **Shape in time** alone repeats the day line; kept only as the "two
  halves" case.
- **Light / heavy** alone is half the answer; "dolu" without "ama sığıyor"
  is pressure. Merged with fit.
- **Bot first person always** is the sende/bende voice again, and the bot
  talks little. Kept for the two moments where holding is the news.
- **No sentence** loses the greeting he asked for and leaves an empty day
  reading as broken.

## Hard cases

- *Deadline already closed:* skipped; the ladder goes on.
- *Two deadlines today:* name only the nearest; the other is in the flow.
- *Long title:* the bot's short name for the thing; if none fits,
  "Bu akşam bir teslim var."
- *Deadline with no time:* "Rapor bugün teslim."
- *Deadline at night for tomorrow morning:* night frame: "Rapor yarın sabah
  teslim."
- *Return at 23:00:* return outranks night: "Yokken her şeyi tuttum." on that
  one open only; the next open follows the normal rule.
- *Deadline passed while away:* the header stays calm; the thing says it
  plainly in the flow ("Pazar geçti"), as product logic 34 has it.
- *New user, nothing held:* "Bugün açık." is still true.
- *After the bot reshuffles a day ("bugün hastayım"):* the sentence follows
  the new day; no mention of what moved (the bot's visit already showed it).

## Two weakest points

1. "Sığıyor" is only honest if free time is known (fixed classes, sleep
   hours: product logic 45, 48). If free time is unknown the rule must fall
   back to "hafif / dolu" and never say "sığıyor"; a wrong "it fits" breaks
   trust, the worst failure here.
2. It is still a sentence at the top, and he distrusts sentences as UI.
   Defence: it does not replace a component, it is the greeting he asked
   for. If it still reads as status text, the fallback is no sentence at
   all: the date and the day line only.

## Runner-up systems (to compare by reading)

**Sıradaki — only the next thing.** The header names what comes next.
"Sırada: Literatür özeti." / "Rapor bu akşam teslim." / "Şimdilik sırada bir şey yok."
Lost because it repeats the first row and has nothing to say at night or after time away.

**Bot konuşur — the bot always speaks, first person.**
"Bugünü hafif tuttum." / "Fazlasını bugüne koymadım." / "Kalanı yarına tuttum."
Lost because the bot claims credit every day; by the twentieth it is wallpaper, and it is sende/bende in a new coat.

## Question for Eren

Gece 23:00'te başlıkta "Kalanı yarına tuttum." okuduğunda içine ferahlık mı
geliyor, yoksa botun başlıkta konuşması fazla mı? (Soruyorum çünkü botun
birinci şahısla konuştuğu iki an bu cümleye bağlı; cevap kuralın 2. ve 3.
basamağını değiştirir.)
