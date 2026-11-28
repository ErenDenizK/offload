# Offload — Product logic (draft 1)

> **Superseded in part (2026-11-28 night).** P3's separate "Whenever" home and
> P5's row of direct action buttons were overturned by Eren (decision log
> §20, §22). The current structure is `sketches/iskelet/SPEC.md`; spread work
> follows `docs/spread_work_model.md`. P1, P2, P4 (tap opens), P6–P9 stand.

Status: the lead's proposal after sketch rounds 1–3. Nothing here is decided
until Eren says so. It exists to find every logical gap early and to squeeze
the answers into a few principles. Minimalism here means arranging everything
that is needed so it takes minimal effort, not removing features.

## 1. Principles (the compression)

**P1 — Two kinds of things: shape and load.**
The *shape* of a day is what happens at a fixed time whether you act or not:
classes, appointments, a flight. Shape is never a to-do; it is not ticked off,
it passes. The *load* is what you have to do. The calendar's strength is
shape, the list's strength is load. Offload shows shape as a quiet rail and
load as things. They are never mixed into one list.

**P2 — Every thing has up to three times, and they are different.**
*Due* (when it must be finished, optional), *window* (the earliest/latest it
makes sense, optional) and *planned* (the day you intend to touch it,
optional). A thing appears in a day only because it is planned there or due
there. A Friday deadline does not live on Friday; it lives in "deadlines"
with a countdown until you or the bot plan a day for it.

**P3 — Four homes, by how a thing relates to time.**
1. **Today** — planned or due today.
2. **Deadlines** — has a due date, sorted by nearness, with what is planned.
3. **Whenever** — no date or a loose window; held, surfaced by the bot on
   light days.
4. **Shape** — the fixed schedule (rail), per day.
Later days are views of the same things, not more lists.

**P4 — One touch grammar, everywhere.**
- Tap a thing: open it. Always. Tap never completes and never deletes.
- The mark on the left of a thing: complete it. Same place at every size.
- Hold a thing: talk about that thing (the bot comes to it and listens).
- Tap the bot: talk about anything.
Nothing else is hidden behind gestures.

**P5 — Two ways to change anything: say it or touch it.**
Whatever the bot can do by voice can be done by hand inside the opened
thing, and vice versa. The opened thing shows only what it has, plus one row
of the few direct actions (today, later, done, drop).

**P6 — Done changes form, it does not vanish.**
A finished thing settles into a thin quiet line where it stood, stays until
the day closes, then moves to the log. It can be brought back with a tap
while it is still on screen. "Dropped" is an honest second ending (not done,
not wanted), also logged. Nothing is silently lost and nothing shouts.

**P7 — Every structural change has a visible cause.**
Nothing appears, disappears, opens or reorders on its own. Either your
finger does it, or the bot visibly does it (flies there, opens the day,
places the thing). This is the motion rule that keeps everything continuous,
and it does not need the full design system to be followed.

**P8 — A group is bounded and tells its size.**
Every group shows a few things and an honest count of the rest. Growth goes
into the count, not into the length of the page.

**P9 — The bot talks like a person who is good at this.**
Short, concrete, about what it did or what it needs. It may notice things
("this has waited three weeks"). It never praises and never nags.

## 2. Scenario audit

Format: situation → proposed answer (principle). "?" marks an open question.

### Capturing
1. Long rambling talk with filler → only caught spans become things; filler is ignored and shown dim (P9).
2. One sentence with three things → three things, each visible in the "understood" list before landing.
3. Misheard word in a title → open the thing, fix the title by hand or say "o sticker değil, stiker" (P5).
4. The app understood a thing I did not mean → drop it from the "understood" list before it lands, or after.
5. Ambiguous time ("akşam") → the bot picks a sensible default and says so; it asks only if the plan depends on it.
6. Ambiguous thing ("şunu halledeyim") → the bot asks one short question with choices.
7. Same thing said twice on different days → the bot merges and says so. ?
8. A thought that is not a task ("bu dönem çok yoruldum") → acknowledged, not turned into a thing. Journal is parked.
9. Capturing while offline → words are kept; things appear when understood; the bot says it is holding the recording.
10. Speaking in a place where I cannot talk → typing reaches the same conversation (see 6. Input).
11. Capturing from outside the app (lock screen, Action Button) → opens straight into listening.
12. I stop mid-sentence and leave → what was said is kept and processed.

### Things
13. Tiny thing (shower) → small form, completes with one touch on its mark.
14. Thing with a deadline and nothing else → lives in Deadlines with a countdown (P2, P3).
15. Deadline thing I want to do today → "Bugün" in its opened view, or say it; it now also shows in Today.
16. Deadline thing I do not want today → nothing to do; it stays in Deadlines. The bot proposes a day only when the countdown gets short.
17. Big work split over days → one thing, with parts on days; today's part shows in Today (P2).
18. I did not do today's part → the bot moves the hours and shows the new split; asks "Olur mu?" only if another day gets heavy.
19. Thing with steps → steps tick inside the opened thing; the last step finishes the thing; finishing the thing finishes all steps.
20. Thing with a window ("in two days") → Whenever, with the window's end shown; becomes a deadline thing on its last day.
21. Thing with no time at all → Whenever.
22. Thing that has waited for weeks → the bot mentions it once on a light day and offers: today, keep holding, drop.
23. Recurring thing (laundry every week) → ? Not in V1 unless it falls out of the schedule work.
24. Thing that depends on another ("after the report") → ? Probably a note in the description, not a feature.
25. Thing tied to a place ("at the stationery shop") → parked (location).
26. Two things that belong together (stickers, screen protector) → the bot may group them under one line ("Alışveriş · 2"). ?
27. Changing a thing's size (small ↔ card) → never asked; the form follows what the thing has (steps, deadline, description).

### Finishing
28. Finish by touch → mark; the thing settles into a thin done line (P6).
29. Finish several by voice → the bot visits each and settles it.
30. Finished by mistake → tap the done line while it is on screen.
31. Decided not to do it → "Vazgeç" in the opened thing; logged as dropped (P6).
32. Where done things go → the log, by day. Reachable from the nav. ?
33. Looking back at a week → log shows what closed each day, quietly, with no totals or streaks.
34. A deadline passed and the thing is not done → stated plainly ("Pazar geçti"), no red; the bot asks once: still needed, new date, or drop.

### The day
35. First open in the morning → overview sentence, the shape of the day, then today's load.
36. Empty day → the overview says so; Whenever offers one or two things, not all.
37. Packed day → shape rail compresses; load is bounded with a count; the bot may say the day is over capacity and propose moving one thing.
38. Two fixed things at the same time → both rail entries get a quiet edge mark and the overview says it.
39. A fixed thing passes → it dims on the rail; nothing to tick.
40. Something comes up ("salı işim çıktı") → the bot reshuffles planned parts, shows the change by visiting it, asks "Olur mu?".
41. End of day with things left → they are held for tomorrow by default; the bot says how many, without blame.
42. I open the app at 23:00 → the overview speaks about what is left of today and about tomorrow.
43. Looking at another day → the same layout for that day (shape + planned + due).
44. Looking at the week → shape density per day and which deadlines fall where. Not a list of everything. ?

### Schedule and calendar
45. Fixed weekly classes → entered once by talking ("pazartesi 9'da calculus var, her hafta"); they are shape (P1). This is the smallest "routines" feature and the planner needs it. Brief says routines are outside V1: the lead proposes bringing in only this part.
46. One-off appointment → shape, with a reminder.
47. Time block I chose ("19:00 Coffs'ta çalışırım") → shape that I made, linked to the thing it serves.
48. Planning needs free time → free time = day minus shape minus sleep hours. Without 45 the planner is blind.
49. Apple/Google calendar → parked. Until then shape is entered by talking.
50. A class is cancelled this week → "yarınki fizik iptal" removes one occurrence.

### Bot and conversation
51. The bot needs an answer → a choice question in the conversation, big options, answer by tap or voice.
52. I want to see what the bot did → the conversation is a short dated log: what I said, what it did.
53. The bot was wrong → say "geri al" or use undo on the log entry.
54. The bot changes things far down the page → it scrolls there and shows them (P7).
55. I talk about one specific thing → hold the thing; the bot listens next to it (P4).
56. Bot while I read → still. It moves only with cause (P7).
57. Bot's look and customizing it → separate round.

### System
58. No API key / key out of budget → capture still works and keeps words; the bot says understanding is paused.
59. Reminder for a fixed thing → notification; tapping opens that day.
60. Widget / lock screen → today's sentence and the next shape entry.
61. First launch → the bot asks for the key and for the weekly schedule by conversation.
62. Privacy → the app says plainly what leaves the device.

## 3. What the audit says we must still decide by prototype

| Question | Prototype | Variants |
|---|---|---|
| How is the home grouped so it does not just grow downward, and where does the schedule live? | `grouping` | A day rail + three bounded groups · B day as a timeline with a tray · C groups by life area |
| What happens when I touch a thing; how do I edit, finish, drop, undo? | `touch` | A open with direct controls · B open with few actions + talk · C hold to talk, bot comes to the thing |
| How do I talk and type, where do questions and the log live, where does the bot sit? | `talk` | A Eren's: tap bot → dated log, two buttons · B tap bot → listening at once, log above · C hold bot to talk, tap for log |

## 4. Proposed uses for the nav bar

Only if the grouping prototype needs places to go: **Bugün** (home),
**Günler** (another day / the week) and **Geçmiş** (the log), with the bot's
home on the right as in Eren's sketch. If the winning grouping has no second
place, the bar is not added just to have one.
