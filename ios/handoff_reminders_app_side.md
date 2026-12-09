# Reminders: the app side (handoff, 2026-12-09)

For the Mac session that owns `ios/Offload`. The design is `docs/research/reminders_proposal_2026-12-09.md`
(accepted whole, decision log §74). The kit side is done and tested on Linux; this brief is everything the
app must add. Feeling to keep: he put it down and walked away; the shelf taps his shoulder once, at the
right moment, and never again.

## 1. What the kit gives you

All in `OffloadKit/Reminders.swift` and `OffloadCore/Model.swift`. Pure, `Sendable`, no clock read, no
UserNotifications.

```swift
// OffloadKit
public struct ReminderSettings: Hashable, Codable, Sendable {
    public static let leads = [15, 30, 60]            // the page's three choices
    public var enabled: Bool                           // "Saatli şeyleri hatırlat"
    public var leadMinutes: Int                        // default lead for fixed entries
    public init(enabled: Bool = true, leadMinutes: Int = 30)
}

public enum ReminderPlan {
    public static let horizonDays = 7, limit = 40, perDay = 4, mergeMinutes = 30, morningAfterDayStart = 60
    public static func plan(_ state: OffloadState, now: Now, settings: ReminderSettings = .init(),
                            day: DaySettings = .init(), calendar: Calendar = .offload) -> [PlannedReminder]
}

public struct PlannedReminder: Hashable, Sendable {
    public enum Kind: String { case before, atHour, merged, morning }
    public var id: String            // "t-<thingID>-<day>-<hhmm>-<hash>" or "m-<day>-<hash>"
    public var kind: Kind
    public var day: Day              // fire day, Core's calendar
    public var time: ClockTime       // fire wall-clock time, Core's calendar
    public var fireDate: Date        // fire instant (absolute), from Core's calendar
    public var things: [ThingID]     // in the order the line names them
    public var line: ReminderLine
    public var closable: Bool        // one plain thing at its hour: carries "Kapat" and "Sonra"
    public var passive: Bool         // morning line: .passive, no sound; others .active, default sound
}

public enum ReminderLine: Hashable, Sendable {
    public struct Item { public var time: ClockTime; public var title: String }
    public struct Due  { public var title: String; public var tomorrow: Bool; public var time: ClockTime? }
    case before(time: ClockTime, title: String, minutes: Int)
    case now(title: String)
    case merged([Item])
    case morning([Due])
    case again(title: String)        // the one "Sonra" repeat; never planned by the kit, made by the app
}

// OffloadCore
extension Thing { public var remindMinutes: Int? }  // nil default, 0 at its hour, -1 never, n minutes before
```

The plan already applies every rule of proposal points 1, 2, 5 and 8: what qualifies, lead times, his
per-thing choice, weekly entries only when he asked, the morning line, the 30 minute merge, four a day,
seven days, 40 in all (earliest kept), nothing for passed fire times, and ids that stay the same for an
unchanged state and change when the words change. The app never re-decides any of this.

`remindMinutes` is set by the agent (`remind_said` / `remind_minutes` on `add` and `edit`); the app has
nothing to do for it except keep the state as it does now.

## 2. Line keys, their arguments, the strings

Times are `ClockTime.hhmm` ("19:00"), the same in both languages. Turkish is the catalog's source language.
The English strings marked (new) are not in the proposal's table; they are the lead's wording and may be
changed. Catalog rules hold: no exclamation marks, no praise, no "görev".

| Case | Arguments | Turkish | English |
|---|---|---|---|
| `.before`, minutes 30 | time, title | "%1$@ %2$@, yarım saat sonra." | "%1$@ %2$@, in half an hour." |
| `.before`, minutes 15 | time, title | "%1$@ %2$@, on beş dakika sonra." | "%1$@ %2$@, in fifteen minutes." (new) |
| `.before`, minutes 60 | time, title | "%1$@ %2$@, bir saat sonra." | "%1$@ %2$@, in an hour." (new) |
| `.before`, other n | time, title, n | "%1$@ %2$@, %3$lld dakika sonra." | "%1$@ %2$@, in %3$lld minutes." (new) |
| `.now` | title | "Şimdi: %@." | "Now: %@." |
| `.merged` | items (time, title) | each item "%1$@ %2$@", joined with ", ", ending "." ("14:00 Danışman, 14:30 Lab.") | same shape |
| `.morning`, due today, no time | title | "%@ bugün." | "%@ today." |
| `.morning`, due today, with time | title, time | "%1$@ bugün %2$@." | "%1$@ today %2$@." |
| `.morning`, due tomorrow, no time | title | "%@ yarın." | "%@ tomorrow." |
| `.morning`, due tomorrow, with time | title, time | "%1$@ yarın %2$@." | "%1$@ tomorrow %2$@." |
| `.again` | title | "%@ duruyor." | "%@ is still here." |

The morning line is its one or two sentences joined with a space, in the given order ("Fizik lab raporu
bugün 23:59. Burs formu yarın."); never a count. Notification title: the bot's name if he gave one,
otherwise none (iOS shows the app name). Render in `Words.swift` beside `placed(_:)`, one switch over
`ReminderLine`.

Other strings (proposal points 4, 6, 7):

| Where | Turkish | English (new) |
|---|---|---|
| Action on a thing at its hour | "Kapat" | "Close" |
| Action on a thing at its hour | "Sonra" | "Later" |
| Page switch | "Saatli şeyleri hatırlat" | "Remind me of timed things" |
| Page lead choice | "Ne kadar önce" | "How long before" |
| Lead options | "15 dk", "30 dk", "1 saat" | "15 min", "30 min", "1 hour" |
| Page note | "Saati olan şeylerde ve teslimi yaklaşanlarda, bir kez." | "For things with a time and deadlines that come near, once." |
| Page note when iOS permission is off | "Telefonun ayarlarında kapalı." | "Turned off in the phone's settings." |
| Button then | "Ayarları aç" | "Open Settings" |
| Permission choice, below the bot's line | "Saati gelince sana haber vereyim mi?" | "Shall I tell you when it is time?" |
| Its answers | "Ver", "Verme" | "Yes", "No" |
| The bot's one line after a refusal | "Tamam, haber vermem; hepsi burada duruyor." | "All right, I won't; everything stays here." |

## 3. What the app must build

### Scheduling (point 8)

1. Keep `ReminderSettings` (Codable) in the app's own storage; it is not in `Snapshot`. Default
   `enabled` is false until permission is granted (the kit's default `true` is only the kit's default);
   `leadMinutes` 30.
2. After every save of the state, on foreground, at day change and on a time-zone change
   (`NSSystemTimeZoneDidChange`): `let plan = ReminderPlan.plan(state, now: Now(Date()), settings: s, day: daySettings)`.
   Read `getPendingNotificationRequests`; remove every pending id that is not in the plan (except a live
   "Sonra" repeat, see below); add every planned id that is not pending. Never edit a request in place:
   changed text already has a new id.
3. Each request: identifier `id`; body the rendered line; title the bot's name or none; trigger at
   `fireDate` (the reschedule on a zone change keeps a calendar trigger right; an interval trigger from
   `fireDate.timeIntervalSinceNow` also works); `interruptionLevel` `.passive` and no sound when
   `passive`, else `.active` with the default sound; category by kind (below); `userInfo` with the thing
   ids, the kind, and the line's own day and time for routing and cleanup.
4. Local `UNUserNotificationCenter` only, no server. No time-sensitive level, no Focus breakthrough.
5. Flagged conflict, unchanged: the app follows Istanbul (§69 open note). A phone elsewhere gets the right
   instant with another local reading. When that note is decided, only Core's calendar changes; the plan
   already takes a `calendar`.

### Categories, tap and actions (point 4)

1. `closable` reminders use a category with two actions, "Kapat" and "Sonra", both
   `.authenticationRequired` (the state file is protected while locked, §69), handled in the background.
   Every other reminder (before, merged, morning) has no actions.
2. "Kapat": closes `things[0]` through the reducer, as a tap on the home does, once. Make it idempotent by
   the notification id: pass `utterance: "notif-<request id>"` to `Reducer.reduce`, whose applied-utterance
   record already refuses a second apply. Save, which reschedules.
3. "Sonra": one repeat an hour later, the thing unchanged: id `<id>-again`, line `.again(title:)`, a
   category with "Kapat" only. The plan never contains it, so the diff in step 2 above must keep a pending
   `-again` request while its thing is open; no second "Sonra".
4. A tap opens the day of the thing (its own day, or the deadline's day for the morning line; not the fire
   day) with the thing highlighted (product logic 59).

### When the time passes (point 5)

Nothing more is sent. On each open, remove delivered reminders whose time ended: fired on an earlier day,
or today with every thing closed or dropped, or today with the line's time before now. No pile of old taps.

### The page "Bildirimler" (point 6)

One switch "Saatli şeyleri hatırlat" (on after permission), the choice "Ne kadar önce" [15 dk] [30 dk]
[1 saat] writing `leadMinutes`, the note "Saati olan şeylerde ve teslimi yaklaşanlarda, bir kez.", and two
SetExample cards built from the real strings: "18:30 · 19:00 Coffs, yarım saat sonra." with no choices,
and "10:59 · Şimdi: Dişçiyi ara." with [Kapat] [Sonra] (render them through the same `ReminderLine`
switch; follow the lead time chosen). With iOS permission off: the note reads "Telefonun ayarlarında
kapalı." with a button "Ayarları aç". "Sana sorabilirim" and its two cards are cut for this version. The
page is hidden until this exists (§73).

### Permission (point 7)

Never at first run. After the first turn that places a thing with a clock time or a near deadline (in
practice: the new state's plan with `enabled: true` is not empty, and he was never asked), below the bot's
line, a code-made choice with the existing choice primitive: "Saati gelince sana haber vereyim mi?"
[Ver] [Verme]. "Ver" opens the system dialog. A system refusal or "Verme": the switch is off, the bot says
once "Tamam, haber vermem; hepsi burada duruyor.", and the app never asks again; the page holds the way
back.

## 4. Build list (from the proposal)

- Scheduler diff (section 3, scheduling).
- Categories and the two actions; background close; the one repeat.
- Tap routing to the day.
- Delivered cleanup.
- The permission choice.
- The Bildirimler page.
- Strings: the table above, page strings, the permission choice, the refusal line, both languages.

## 5. The two app tests

1. UI test: add "19:00 Coffs" (a fixed entry today, before 18:30) and find exactly one pending request,
   firing at 18:30, with the body "19:00 Coffs, yarım saat sonra.".
2. Background "Kapat" closes the thing once: the same action delivered twice applies one close (the second
   is a replay that changes nothing), and nothing about that thing is pending after the save.

## 6. Notes from the kit side

- The cap of four a day counts the morning line too (literal reading of point 2). 40 cannot bind under
  four a day for seven days (at most 28); it stays as a guard.
- A thing he marked "never" (-1) also leaves the morning line.
- Merged reminders fire at the earliest of their times and list items in the order of the things' own
  times; they have no actions even when one item is a plain thing at its hour.
- Unset `remindMinutes` is not written to the file, so an older build still reads a newer file; no state
  version bump.
