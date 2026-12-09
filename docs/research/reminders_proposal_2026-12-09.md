# How a thing with a time comes back to him (2026-12-09)

Feeling served: he put it down and walked away; the shelf taps his shoulder once, at the right moment, and never again. One proposal, buildable without asking Eren (ROUTE 4.1, SCREENS S8).

## Five shapes tried

1. **Almost nothing:** fixed entries only, 10 minutes before. Tired view: trusted, but 10 minutes is too late to leave for Coffs, and "Fizik lab raporu bugün 23:59" never comes back. Keep its rarity.
2. **Daily digest:** one 08:30 line every day. Ignored by day four, like every app's digest. Cut, except on days a deadline is near.
3. **Everything with a date**, parts of day included ("yarın sabah"). Invents clock times (§71 forbids) and becomes noise. Cut.
4. **Asking notifications** (§47, the two cards). Best idea, heaviest build (background drafts, decline memory, caps); a wrong offer at 18:40 feels like a reproach. Later.
5. **Escalating:** repeat until answered. A nag. Cut.

Merged: shape 1 with a useful lead time, plus a morning line that exists only when a deadline is today or tomorrow.

## The answer

**(1) What gets one.** An open thing with a clock time on one day (fixed entries and plain things he gave an hour, "11'de dişçiyi ara"). An open deadline due today or tomorrow, folded into the morning line. Never: things on a day without an hour, parts of day, work shares, waiting things, closed or dropped things, passed deadlines, weekly entries (routine; he knows his classes) unless he asks for that entry. Reason: only what he pinned to the clock, or what is due, is worth an interruption.

**(2) When.** Fixed entry: 30 minutes before (enough to leave, not enough to forget again). Plain thing with an hour: at the hour (it is an action he does then). He changes a single thing by speaking ("yarım saat önce haber ver", "buna haber verme"); the global default is a three-step choice on the Bildirimler page (15 dk, 30 dk, 1 saat). Deadlines: one morning line at `dayStart` + 60 min (09:00) on the day before and the day of, only while open, at most two titles, nearest first, never a count. Quiet hours: none for timed things (he chose that hour; a 07:30 flight needs its 07:00); the morning line never fires before `dayStart`. Cap: two reminders within 30 minutes merge into one; at most 4 a day, earliest kept.

**(3) Words.** Title: the bot's name if he gave one; otherwise none (iOS shows the app name). Time first, so Turkish needs no suffix.

| Kind | Turkish | English |
|---|---|---|
| Fixed, before | "19:00 Coffs, yarım saat sonra." (15: "on beş dakika sonra", 60: "bir saat sonra", other: "{n} dakika sonra") | "19:00 Coffs, in half an hour." |
| Thing at its hour | "Şimdi: Dişçiyi ara." | "Now: Call the dentist." |
| Merged | "14:00 Danışman, 14:30 Lab." | same shape |
| Morning line | "Fizik lab raporu bugün 23:59. Burs formu yarın." | "Physics lab report today 23:59. Scholarship form tomorrow." |
| "Sonra" repeat | "Dişçiyi ara duruyor." | "Call the dentist is still here." |

**(4) Tap and actions.** A tap opens that day with the thing highlighted (product logic 59). Fixed entries and the morning line: no actions (a meeting is not closed by a button). Thing at its hour: "Kapat" closes it through the reducer in the background, like a tap on the home; "Sonra" sends one repeat an hour later, thing unchanged, and the repeat carries only "Kapat". Both require unlock (`.authenticationRequired`), because the state file cannot be read while locked (§69).

**(5) When the time passes untouched.** Nothing more is sent. The thing rolls into today as a fact (§69). On the next open, delivered reminders whose time ended are removed from Notification Center, so no pile of old taps remains.

**(6) "Sana sorabilirim" and its two cards.** Cut for this version; asking stays where it already works, as the in-app offer on opening (Offers.swift). The page becomes: one switch "Saatli şeyleri hatırlat" (on after permission), the lead choice "Ne kadar önce" [15 dk] [30 dk] [1 saat], one note "Saati olan şeylerde ve teslimi yaklaşanlarda, bir kez." and two SetExample cards built from the real strings: "18:30 · 19:00 Coffs, yarım saat sonra." with no choices, and "10:59 · Şimdi: Dişçiyi ara." with [Kapat] [Sonra]. If iOS permission is off: the note reads "Telefonun ayarlarında kapalı." with a button "Ayarları aç".

**(7) Permission.** Never at first run. After the first turn that places a thing with a clock time or a near deadline, below the bot's line, a code-made choice (the existing choice primitive): "Saati gelince sana haber vereyim mi?" [Ver] [Verme]. "Ver" opens the system dialog. System refusal or "Verme": the switch is off, the bot says once "Tamam, haber vermem; hepsi burada duruyor.", and the app never asks again; the page holds the way back.

**(8) iOS shape.** Local `UNUserNotificationCenter` only, no server. Pure logic in OffloadKit beside `Offers`: `ReminderPlan.plan(state, now, settings: ReminderSettings, day: DaySettings) -> [PlannedReminder]`, each with a stable id (`t-<thingID>-<day>-<hhmm>`, `m-<day>`), fire Day and ClockTime, thing ids, and a line key plus arguments (the app's String Catalog renders words, as with `PlacedSummary`). Horizon 7 days, hard limit 40 requests (headroom under iOS's 64, earliest kept). The app, after every save, on foreground, at day change and on a time-zone change: reads pending, removes ids not planned, adds new ones; changed text gets a new id. Fire dates come from Core's calendar (Europe/Istanbul, Time.swift) as absolute dates. **Conflict to flag:** a phone outside Istanbul gets the right instant but a wrong local reading; when §69's open note is decided (ROUTE stage 3), only Core's calendar changes. Fixed and hour reminders use `.active` with the default sound; the morning line is `.passive`, silent.

**(9) Agent tools.** The smallest version needs none: every rule above works from today's state. This version adds one optional field, `remindMinutes: Int?` on `Thing` (nil = default, 0 = at the hour, -1 = never), set by `add` and `edit` through `remind_said`, checked against his words like dates (§71). The view shows it so the bot can say "Yarım saat önce haber vereceğim." Prompt: the app reminds by itself; set the field only when he speaks about being told.

**(10) Left out.** Asking notifications; weekly reminders by default; parts of day; snooze chains; location; widgets and Live Activities; time-sensitive breakthrough of Focus; push; calendar import; any notification about a passed date.

## Hard cases

- 23:00 plan: its 22:30 reminder fires; quiet hours do not bend a chosen hour.
- Thing moved or closed after scheduling: the save reschedules; the old id disappears.
- Five classes on one day, all one-off: merges plus the cap of four; the home still shows all.
- Many reminders a week ahead: the 40-limit keeps the nearest; later ones join as days pass, because every open reschedules.
- "Kapat" from the lock screen: unlock first, then it closes once (op idempotent by notification id).

## Build list

**Kit/Core:** `ReminderPlan` and types; `remindMinutes` with a state migration; `remind_said` on `add`/`edit` with the §71 check; view line.
**App:** scheduler diff, categories and two actions, background close, tap routing to the day, delivered cleanup, the permission choice, the Bildirimler page.
**Strings:** the table above, page strings, permission choice, refusal line, both languages.

**Tests (kit):** each kind's inclusion and exclusion; 30-minute and at-the-hour leads; override 0 and -1; morning line only for open deadlines today or tomorrow, two titles, nearest first; merge window; cap of four; 40-limit earliest kept; stable ids across unchanged state; closing removes; Istanbul calendar across DST-free dates and a device in another zone; `remind_said` refused when the words are not his. **App:** a UI test that adds "19:00 Coffs" and finds one pending request at 18:30; background "Kapat" closes once.

## Weakest points

1. 30 minutes before is a guess; Coffs may need an hour, a class ten minutes.
2. Weekly entries silent by default may let him miss a class he forgets.
