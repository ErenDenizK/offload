# Notifications that ask: the app side (handoff, 2026-12-10)

For the Mac session that owns `ios/Offload`. The design is
`docs/research/asking_notifications_proposal_2026-12-10.md`, accepted in decision log §91. The kit side is
done and tested on Linux; this brief is everything the app must add. Feeling to keep: the shelf notices,
once, the one thing that time alone made untrue, and offers the fix in one tap; silence is an answer too.

Unlike reminders, the app does not call a planner. The Session plans, stores and answers; the app
schedules the one request the Session names, forwards the buttons, and shows one line.

## 1. What the kit gives you

`OffloadKit/Asks.swift`, plus four events and four read-only properties on `Session`. Pure, `Sendable`,
no clock read, no UserNotifications.

```swift
public enum AskAction: String, Codable {      // the raw value is the notification action identifier
    case tomorrow = "ask.tomorrow"             // "Yarına al"
    case close    = "ask.close"                // "Kapat"
    case move     = "ask.move"                 // "Ertesi güne al"
    case leave    = "ask.leave"                // "Kalsın"
}

public enum AskLine {                          // the body, as a key with its arguments
    case stillHere(title: String, time: ClockTime)      // "Dişçiyi ara duruyor. Yarın 11:00 olsun mu?"
    case tomorrowDoesNotFit(moving: String)              // "Yarına hepsi sığmıyor. Fatura öde ertesi güne alayım mı?"
}

public struct PlannedAsk: Hashable, Codable, Sendable {
    public enum Kind: String { case passed, full
        public var category: String            // "ask.passed" / "ask.full": the notification category
        public var actions: [AskAction]        // [.tomorrow, .close] / [.move, .leave], in order
    }
    public var id: String                      // "a-<day>-<kind>-<thingID>-<hash>": the request identifier
    public var kind: Kind
    public var day: Day, time: ClockTime       // always the day it was planned on, at the slot (20:30 by default)
    public var fireDate: Date                  // the fire instant in the Session's calendar
    public var thing: ThingID
    public var title: String, from: When, to: When
    public var line: AskLine
    public var actions: [AskAction]
    public var passive: Bool                   // always true: .passive, no sound
}

public struct AskNotice: Hashable, Codable, Sendable {
    public enum Result: String { case closed, moved, stale }
    public var id: String, result: Result, title: String, day: Day
}

// Session
case asking(Bool)                              // the switch "Sana sorabilirim"
case reminders(ReminderSettings)               // the reminder page's settings, after every launch and on every change
case remindedLater(ThingID)                    // "Sonra" was tapped on that thing's reminder
case askAnswered(id: String, AskAction)        // a button of an ask

public var ask: PlannedAsk?                    // the one ask to have scheduled (or the one that fired and waits)
public var asking: Bool                        // the switch as stored (in the snapshot, like `knows.on`)
public var askNotice: AskNotice?               // the one line to show on the home
public var canUndoAsk: Bool                    // show "Geri al" beside it; the tap is the plain `.undo`
```

`AskPlan.plan(...)` is public too, but the app does not need it. `AskPlan.slot()` gives the slot's
clock time for the settings card.

The Session already applies every limit of §91: one silent slot (night start minus 90 minutes), nothing
when a fixed entry covers the slot or a reminder (or a "Sonra" repeat) fires within 30 minutes of it, one a
day, three in any seven days, one ask per thing ever, never a second while one that fired waits, a kind
off after three in a row unanswered or declined, nothing while the switch or reminders are off. The app
never re-decides any of this.

Storage: `Snapshot.asks` (optional; absent until he turns the switch on, so old files and files of people
who never turn it on are unchanged). "Bütün verileri sil" resets it through `.eraseAll`. The export leaves
it out. Nothing to do in the app for any of that.

## 2. What the app must build

### Telling the Session

1. After every `Session(...)` you make (launch, reload, sample day, background launch) and whenever the
   reminder page changes: `session.handle(.reminders(reminderSettings), at: Date())`. Until it is sent
   the Session plans no ask (its own default is "reminders off"). It survives `.eraseAll`. It returns
   `[.persist]` only when the pending ask changed.
2. In the "Sonra" branch of `notificationResponse`: also `session.handle(.remindedLater(thing), at: Date())`
   and save. "Sonra" is an answer, so that thing is not asked about that evening.
3. Every change to his things must go through `session.handle` (as taps and "Kapat" from a reminder do
   now), so the pending ask follows it. If any path writes the state another way, send `.reminders(...)`
   again afterwards: it re-plans.

### Scheduling

After every `.persist`, on foreground, at day change and on a time-zone change (the same moments as the
reminder diff), read `session.ask`:

- Remove every pending request whose identifier starts with `a-` and is not `session.ask?.id`.
- If `session.ask` is there, its `fireDate` is in the future and no request with its id is pending, add
  it: identifier `id`; body the rendered `line`; title the bot's name or none; trigger at `fireDate`;
  `interruptionLevel = .passive`, no sound; `categoryIdentifier = ask.kind.category`; `userInfo` with the
  thing id and the kind.
- Never schedule an ask whose `fireDate` has passed: that one already fired and waits for his answer.
- A sample day (`remindersPaused`) schedules no ask, like reminders.

At most one ask request is ever pending. The day's ceiling is four reminders plus one ask; asks do not
take a reminder's place.

### Categories and actions

Two categories, registered beside the reminder ones:

| Category | Actions (identifier, title) |
|---|---|
| `ask.passed` | `ask.tomorrow` "Yarına al", `ask.close` "Kapat" |
| `ask.full` | `ask.move` "Ertesi güne al", `ask.leave` "Kalsın" |

All four with `.authenticationRequired` and without `.foreground` (the state file is protected while the
phone is locked, §69; the answer is applied in the background).

### The handler

For a response whose action identifier is one of the four (`AskAction(rawValue:)`):

1. Load the snapshot as the reminder "Kapat" does (`reloadIfWaiting()`), send `.reminders(...)`.
2. `let effects = session.handle(.askAnswered(id: response.notification.request.identifier, action), at: Date())`.
3. On `.persist`: save, then run the reminder diff and the ask diff (a "Yarına al" gives the thing a new
   reminder tomorrow).
4. Do not send `.appeared` in this path: the app did not open. `.appeared` is what ends an unanswered
   ask and what shows the line, so it must come only from a real open.

The Session does the rest: it applies only if the ask is the pending one and the thing is still open
with the same title and place, a move's target is still ahead, and the effect is that one row; it applies
once (a second delivery returns no effects); it never calls the model, never drops, never touches a work.
A tap on the notification's body is the default action: open the app as usual (that open counts the ask
as not answered, which is the design: silence and "I looked" are both fine).

### At the next open

On foreground, after `.appeared`: remove delivered notifications whose identifier starts with `a-`
(like the ended reminders). Then show `session.askNotice`, if any: one line in the second tone under the
day line (the place of §79's waiting words), with "Geri al" only while `session.canUndoAsk`. "Geri al"
sends the ordinary `.undo`. The Session removes the line at his next change, or at the first open on a
later day; the undo ends at midnight or at his next change. Nothing is shown for an ask he did not
answer, or for "Kalsın".

### The settings row

On "Bildirimler", under "Saatli şeyleri hatırlat":

- Switch "Sana sorabilirim", bound to `session.asking`, writing `.asking(on)`. **Off by default**; his
  earlier "Ver" does not turn it on (§91). Dimmed and inactive while reminders are off (the Session also
  plans nothing then; leave the stored value as it is, so it comes back with reminders).
- Note under it, and a SetExample card: "20:30 · Dişçiyi ara duruyor. Yarın 11:00 olsun mu?" with
  [Yarına al] [Kapat]. Render it through the same `AskLine` switch; take the time from `AskPlan.slot()`.
- Turning it on needs no second iOS permission question.

## 3. Strings

Turkish is the source language. English is the proposal's. Catalog rules hold: no exclamation marks, no
praise. Keys are proposed; times are `ClockTime.hhmm`.

| Proposed key | Turkish | English |
|---|---|---|
| `ask.stillHere %@ %@` (title, time) | "%1$@ duruyor. Yarın %2$@ olsun mu?" | "%1$@ is still here. Tomorrow %2$@?" |
| `ask.tomorrowFull %@` (title) | "Yarına hepsi sığmıyor. %@ ertesi güne alayım mı?" | "Not all of it fits tomorrow. Shall I move %@ to the next day?" |
| `ask.action.tomorrow` | "Yarına al" | "Tomorrow" |
| `reminder.close` (exists) | "Kapat" | "Close" |
| `ask.action.move` | "Ertesi güne al" | "Move it" |
| `ask.leave` (exists) | "Kalsın" | "Leave it" (check the existing English) |
| `ask.notice.closed %@` | "%@: bildirimden kapattım." | "I closed %@ from the notification." |
| `ask.notice.moved %@` | "%@: bildirimden taşıdım." | "I moved %@ from the notification." |
| `ask.notice.stale %@` | "%@ için bildirimdeki soru eskimişti; bir şey değiştirmedim." | "The question about %@ had gone out of date; I changed nothing." |
| `bot.undo` (exists) | "Geri al" | |
| `settings.notify.ask` | "Sana sorabilirim" | "I can ask you" |
| `settings.notify.ask.note` | "Akşam, en çok bir kez; cevabı bildirimden verirsin." | "In the evening, at most once; you answer from the notification." |

The catalog has an older `settings.notify.on` ("Sorabilirim" / "I may ask"); if nothing uses it after
this, the catalog test will ask for it to go. Notification title: the bot's name if he gave one, else none.

## 4. Simulator and phone

**Simulator:** the ask request appearing after an open with the switch on (one pending `a-` request at
20:30, body "Dişçiyi ara duruyor. Yarın 11:00 olsun mu?"), its replacement and removal as things change,
the two buttons per category, the background handler for each of the four actions, the same action
delivered twice applying once, the line with "Geri al" at the next open and its undo, the stale line, the
settings row and its dimming.

**Phone only:** the authentication prompt when a button is tapped on the lock screen (and that the
protected file reads after it), whether a passive notification at 20:30 is seen at all, what iOS does
with a passive ask while the app is in the foreground, and how it feels over a week.

Two app tests, as for reminders: (1) with the switch on and "Dişçiyi ara" at 11:00 today, exactly one
pending `a-` request at 20:30 with the body above and the category `ask.passed`; (2) "Yarına al"
delivered twice moves the thing once, leaves a reminder for tomorrow 11:00 pending, and the next open
shows the line with "Geri al".

## 5. Choices made on the kit side

Where the proposal was open, the smaller sound thing was taken. For the lead to accept or change:

1. **The Session plans, not the app.** The proposal sketched `AskPlan.plan` called by the app with a
   history. The pending ask must be stored for the answer to be checked against, so the Session re-plans
   after every saved event and exposes `ask`. The switch lives in the snapshot (like `knows.on`) because
   "off and on again brings a kind back" needs the kit to see the change.
2. **"Its reminder got no answer" by rule.** The kit cannot see notifications. A thing qualifies when
   today's reminder plan (computed from the day's start, with the current settings) holds a reminder for
   it alone at its hour with "Kapat" and "Sonra", it is still open (so no "Kapat"), and no `.remindedLater`
   came for it today. So no ask when he silenced the thing (-1), gave it a lead (told before, no
   buttons), when its reminder merged with another, or when the day's cap of four cut it.
3. **Only an hour that passed today.** A thing whose hour passed on an earlier day is not asked about
   (the proposal's "the other rolls as a fact"). With "one ask per thing, ever" this keeps the first kind
   to the evening of the day itself.
4. **A thing due today or tomorrow is not asked about:** "Yarın 11:00" would lie past its own deadline.
5. **"Unchanged" at answer time** means: the thing is open, a plain thing, with the same title and the
   same place as when asked, and the re-simulated effect is exactly that one row with no consent needed.
   Day loads are not compared (they differ the next morning by construction). "Kapat" has no target, so it
   applies on any later day while the thing is unchanged; "Yarına al" until its target hour passes;
   "Ertesi güne al" until the full day itself has passed.
6. **A stale answer is recorded, not shown at once:** the next open gets `.stale` for the proposal's line
   ("...eskimişti; bir şey değiştirmedim."). Nothing changes and no notification is sent. It counts
   neither as an answer nor as silence for "three in a row".
7. **Storing the result for a later undo (named by the proposal as kit work):** `Outcome` is not made
   storable. Only the things as they were are stored (one thing in practice); `Reducer.restoring` (new, in
   Core) makes an undoable outcome from them at the next open, and the existing `.undo` takes it back. Its
   window is the rest of that day instead of the two minutes after a placing, and it ends with his next
   change like every undo. The line is not a `BotLine` case (that would break the app's exhaustive
   switch); it is `askNotice`.
8. **"Too full" for a chosen day (named by the proposal as kit work):** no day-parameterised
   `Offers.tooMuch(on:)` was needed. The planner asks `Offers.first` what it would say at the night's
   start today, which is the header's "tomorrow". The opening offer's logic is unchanged. A deadline
   offer for tomorrow comes first there too, and then there is no ask (code has no move for it).
9. **"Only when that offer was not shown in the app that day"** is checked against the Session's shown
   offers, but with the default hours it cannot bind: the opening offer about tomorrow appears from 22:00,
   after the 20:30 slot. What does bind is the other direction, built here: an ask about a full day that
   he answered (yes or "Kalsın") keeps the opening offer about that day away, that night and the next
   morning. An unanswered one does not: the full day meets him as the offer, as the proposal says.
10. **An ask counts as sent when its fire time passes** while it is the pending one. The kit cannot know
    whether iOS showed it. If the app was in the foreground at 20:30, or the permission was withdrawn in
    iOS, it still counts (one a day, and one quiet ask at the next open).
11. **Turning the switch off** withdraws an ask that has not fired, and records one that has (so the day
    and the thing still count) without adding to the quiet run. Turning it on clears the quiet runs only;
    the per-thing and weekly records stay.
12. **Quiet hours:** there is one slot and it lies inside his day by construction. If the settings leave
    no room (the slot would fall before the day's start or inside the night), there is no slot and no ask.
13. **No trace record** is written for an ask or its answer (the trace is about utterances).

Not built, as in the proposal's section 8: asks about works, weekly entries or waiting things; morning
asks; per-kind switches.
