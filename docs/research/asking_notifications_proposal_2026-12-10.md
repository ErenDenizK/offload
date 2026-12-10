# Notifications that ask: the first version (2026-12-10)

Feeling served: the shelf notices, once, the one thing that time alone made untrue, and offers the fix in one tap; silence is an answer too. Builds on §47 (his "program değişti, ya da kaçırdın, akıllı önerilerle bildirim sorar"), §74 and `Offers.swift`.

## 1. Two kinds, one evening slot

| Kind | Fires when | Body TR / EN | Actions TR / EN | Does |
|---|---|---|---|---|
| **Pinned, passed** | A plain thing he gave an hour, still open, whose at-hour reminder fired and got no answer (no Kapat, no Sonra); hour at least 60 min before the slot | "Dişçiyi ara duruyor. Yarın 11:00 olsun mu?" / "Call the dentist is still here. Tomorrow 11:00?" | "Yarına al" / "Tomorrow" · "Kapat" / "Close" | `move(id, .time(next day, same time))`, which gives it a new reminder · `close(id)` |
| **Tomorrow is too full** | Tomorrow's header would be `tooMuch` and `Offers.movable` gives a clean move of a small thing (never a work); not already shown as the in-app offer that day | "Yarına hepsi sığmıyor. Fatura öde ertesi güne alayım mı?" / "Not all of it fits tomorrow. Shall I move Pay the bill to the next day?" | "Ertesi güne al" / "Move it" · "Kalsın" / "Leave it" | the offer's simulated draft (`move`) · nothing; that day's offer key counts as answered |

Both bodies reuse existing strings (`.again`, `header.tooMuch.tomorrow`, `offer.dayDoesNotFit`). Title: the bot's name or none.

**Moment:** one slot a day, `nightStart` − 90 min (20:30 by default). If a fixed entry covers it or a reminder fires within 30 minutes of it, there is no ask that day. Both kinds qualify: "pinned, passed" goes first, because it has no other way back (a passed hour is never reminded again), while a full tomorrow still meets him as the in-app offer.

**Limits:** at most one ask a day and three in any seven days. At most one ask is pending, and only today's, planned at an open or an answer. So an ask that fired and went unanswered is never followed by another until he opens the app. Asks are `.passive`: silent, no sound. One ask per thing, ever. A kind whose last three asks went unanswered or got "Kalsın" turns off for good, without a word. Turning the switch off and on again brings it back.

**The guilt test:** an ignored ask changes nothing. The thing rolls as usual (§69), the full day meets him as the in-app offer, and neither thing is asked about again. Nothing counts, nothing piles up, and no line ever mentions an ask he did not answer.

## 2. Answered without opening the app

Both actions are background actions with `.authenticationRequired`, since the state is locked while the phone is (§69). The planned draft is stored under the request id. The handler re-simulates it on the current state and applies it through the reducer with `utterance: "ask-<request id>"`, so a second delivery does nothing. It then saves and reschedules. It applies only if the effect is unchanged and the move's target is still ahead.

- **Safe there:** close, and move by a code-made draft.
- **Never there:** a model call, a proposal the model wrote, a drop, anything touching a work's shares (§71 needs his spoken yes), any text reply.

**At the next open**, one line in the second tone under the day line (the same place as §79), with "Geri al":
- TR "Dişçiyi ara: bildirimden kapattım." / "Fatura öde: bildirimden taşıdım."
- EN "I closed Call the dentist from the notification." / "I moved Pay the bill from the notification."

"Geri al" is `Reducer.undo` on the stored outcome. It is offered until midnight (§78) or until his next change, whichever comes first.

**A stale answer** changes nothing. The line reads:
- TR "Fatura öde için bildirimdeki soru eskimişti; bir şey değiştirmedim."
- EN "The question about Pay the bill had gone out of date; I changed nothing."

"Kalsın" leaves no line. Delivered asks are removed at the next open, like reminders.

## 3. Budget and permission

**Budget:** two budgets. Reminders (four a day) are his own clock; an ask is the bot's initiative. Sharing one budget would let a question push out a reminder he pinned. The day's ceiling is therefore 4 + 1.

**Permission:** the same iOS permission. No second question is asked. "Ver" turns both switches on; "Verme" turns both off, and the app never asks again.

## 4. No model

Planned by rule in the kit, beside `ReminderPlan` and `Offers`. The answer arrives offline, possibly locked, without a network. It must be the same every time and free. Its consent is a single tap on a move simulated in advance. The "smart" part is the planner's facts, not generated words.

## 5. Settings

On the Bildirimler page, under "Saatli şeyleri hatırlat":
- **Switch:** "Sana sorabilirim" / "I can ask you" (the cut card's own words). It is dimmed and inactive while reminders are off.
- **Note:** "Akşam, en çok bir kez; cevabı bildirimden verirsin." / "In the evening, at most once; you answer from the notification."
- **Example card (SetExample):** "20:30 · Dişçiyi ara duruyor. Yarın 11:00 olsun mu?" with the buttons [Yarına al] [Kapat].

## 6. Build plan

**Kit, all verifiable on Linux:**
1. `AskPlan.plan(state, now, reminders:, history:, settings:, day:) -> PlannedAsk?`, pure. A `PlannedAsk` carries an id `a-<day>-<kind>-<thing>-<hash>`, the kind, `fireDate`, the thing, a `Draft`, a line key and its arguments.
2. A day-parameterised `Offers.tooMuch(on:)`.
3. `AskHistory` (Codable), holding what was sent, answered and silenced.
4. `AskAnswer.apply(draft, state, now) -> .applied(Outcome) | .stale`.
5. Making `Outcome` storable.

Tests cover:
- each kind's inclusion and exclusion: fixed entry, work, a Sonra given, `remindMinutes` -1, hour too late;
- the slot blocked by an entry or a reminder;
- one a day and three a week;
- no ask without an open;
- three silent asks turning a kind off;
- re-simulation with the same effect, and with a changed effect or a passed target, giving stale;
- idempotence;
- undo restoring the exact state.

**App:**
1. Two categories, both with background actions.
2. Ask scheduling alongside the reminder diff, with at most one pending ask.
3. Recording delivered asks as sent at open.
4. The handler.
5. The home line with Geri al.
6. The settings row and the card.
7. The strings.

**Simulator:** scheduling, the action buttons, the background handler, the undo line.

**Phone only:** the authentication prompt on the lock screen, whether a passive notification is ever seen at 20:30, how it feels over a week.

## 7. Rejected, one line each

- **"Dişçi oldu mu?" on a fixed entry:** fixed entries pass by themselves, so the picture is already true. Asking makes him account for himself.
- **Evening carry "Bugünden kalan iki şeyi yarına alayım mı?":** rolling already does it without him, and the line counts what is left.
- **Deadline tomorrow with an unplaced share:** code has no ready move, and an ask that only says "open the app" is forbidden. The morning line already names it.
- **"Program changed, keep it?":** its "Geri al" would cross midnight.
- **Shared reminder budget:** a question would push out his own reminders.
- **Model-written asks:** not available offline or while the phone is locked, cost money, and can't be checked.
- **Sound, repeats, text replies:** nags, or the model.

## 8. Not in the first version

Asks about works, weekly entries or waiting things; morning asks; a third kind; per-kind switches; time-sensitive delivery.

## Hard cases

- **He did it but never ticked it:** at 20:30 "Kapat" closes it from the lock screen, and the picture is true by morning.
- **He closed it at 19:00:** the save reschedules and the ask is gone.
- **He answers "Yarına al" the next morning at 09:00:** the target, today 11:00, is still ahead and the effect is unchanged, so it applies. Answered at 12:00, it is stale.
- **Two passed things:** the earlier hour is asked. The other rolls as a fact, and both stay true.
- **He doesn't open the app for three days:** no asks at all.

## Weakest points

1. Counting unanswered asks toward "off for good" may switch off a kind for someone whose phone was in a drawer.
2. A passive 20:30 notification may go unseen. That is calm, but if it happens often the feature does nothing.

## For Eren (one question)

Hatırlatmalara "Ver" dediğinde, akşam sorabilmem de kendiliğinden açık gelsin mi, yoksa ilk seferinde ayrıca mı sorayım?
