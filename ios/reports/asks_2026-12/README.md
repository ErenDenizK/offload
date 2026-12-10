# Notifications that ask: the app side (decision §91, ios/handoff_asks_app_side.md)

Simulator only (own simulator, iOS 26, Turkish). Nothing is on the phone.

## What was built

- **Telling the Session.** `.reminders(settings)` goes before every sync of what iOS holds: after every save, on
  foreground, at day change, on a time-zone change, when the page changes, when iOS's permission is read, and at
  launch. A new Session hears it on its first sync.
  - The settings sent are the effective ones: on only while the switch is on, iOS allows it, and no sample day is loaded.
  - At launch, while iOS's permission is not yet read and the page is on, nothing is sent. This keeps a planned ask from being withdrawn and planned again a moment later.
  - "Sonra" on a reminder also sends `.remindedLater(thing)`.
- **Scheduling** (`Notifier.sync`, the same pass as the reminders):
  - every pending `a-` request that is not `session.ask?.id` goes;
  - `session.ask` is added when it is not pending and its fire instant is ahead;
  - each request is passive, with no sound, the kind's category, and `userInfo` thing, kind, day and time;
  - a sample day schedules none.
- **Categories:** `ask.passed` has "Yarına al" and "Kapat"; `ask.full` has "Ertesi güne al" and "Kalsın". All four actions are `.authenticationRequired` and none is `.foreground`.
- **Handler:** an action that is an `AskAction` loads the waiting file, tells the reminders, sends `.askAnswered(id:_:)`, and on `.persist` saves and runs both diffs. No `.appeared` is sent.
- **At the open:** after `.appeared`, delivered `a-` notifications are removed. Then `askNotice` shows as one line in the second tone under the day line (where §79's waiting words sit), with "Geri al" while `canUndoAsk`.
  - "Geri al" sends the plain `.undo`.
  - The bot's float hides its own "Geri al" while the ask's undo is up, so the old "Koydum." does not offer to undo the ask.
- **Settings › Bildirimler:** the switch "Sana sorabilirim" sits under "Saatli şeyleri hatırlat".
  - It is off by default.
  - It is dimmed and disabled while reminders are off.
  - Below it: the note, and a card for 20:30 (`AskPlan.slot()`) rendered through the same `AskLine` switch.
- **Strings:** the brief's keys, inserted in place. `settings.notify.on` is still used (the Settings row's value), so it stays.
- **Debug only** (used by the tests):
  - `-clockAt HH:mm` and `-clockDay n` move the app's clock. An ask's fire instant is shifted back to the phone's clock.
  - `-asking` turns the switch on.
  - `-askAnswerTwice <action>` delivers a button twice before the open.

## Tests (`AsksUITests`, all green; `RemindersUITests` close-twice still green; kit 265 green)

| Test | Checks |
|---|---|
| testOneAskPendingAtTheSlot | "Dişçiyi ara" at 11:00 today, 19:00, switch on: exactly one pending ask, at 20:30, body "Dişçiyi ara duruyor. Yarın 11:00 olsun mu?", category `ask.passed`. The switch turned off withdraws it. |
| testTomorrowTwiceAppliesOnceThenUndo | At 20:35, "Yarına al" delivered twice applies once. Exactly one pending reminder: tomorrow 11:00 "Şimdi: Dişçiyi ara.". No ask pending. The open shows "Dişçiyi ara: bildirimden taşıdım." with "Geri al", and the undo takes the move and tomorrow's reminder back. |
| testStaleAnswerShowsTheStaleLine | The answer comes the next day at 11:30, after its target: nothing changes. The open shows "Dişçiyi ara için bildirimdeki soru eskimişti; bir şey değiştirmedim.", without "Geri al". |
| testSwitchDimmedWithoutReminders | With reminders off, the switch is shown dimmed and does not respond. |

## Screens

- asks_settings_on.png
- asks_settings_off.png
- asks_settings_dimmed.png
- asks_home_line.png
- asks_home_undone.png
- asks_home_stale.png

## Not covered here (phone only, per the brief)

- The authentication prompt for a button on the lock screen, and that the protected file reads after it.
- Whether a passive notification at 20:30 is seen at all.
- What iOS does with a passive ask while the app is in front (the delegate presents it as a banner, like a reminder).
- How it feels over a week.

The `ask.full` kind's buttons are registered, but no test reaches a full day.
