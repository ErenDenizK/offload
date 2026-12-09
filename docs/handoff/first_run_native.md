# First run, native: the build brief

For the Mac session (owner of `ios/Offload`). From the lead, 2026-12-09. ROUTE D1 and D2. Everything needed is in
this file; nothing here waits for Eren. Where a record was silent, section 7 names the default chosen and why.

Sources read: board round 3 (`sketches/flow/whiteboard.html`, `sketches/flow/NOTES.md`), `docs/SCREENS.md` D and E,
decision log §63 to §67 and §73 to §75, `docs/research/reminders_proposal_2026-12-09.md` point 7,
`docs/research/key_cost_speed_2026-12-09.md` section 3, `docs/research/walk_review_2026-12-06.md`,
`docs/research/interaction_map_2026-12-06.md` (the five rules), and the app's code as of today.

Where the board and a later decision disagree, the later decision wins:
- Waking: the board says "by itself or at a touch"; §73 says at his touch only. Built: at his touch only.
- Empty home: the board leaves layout A or B to him; §73 says the clock page of §66 and the other layout is deleted
  (that deletion is ROUTE B5, not this brief; the first run shows whatever `ClockPage` shows).
- World step: the board draws two worlds; §73 adds the plain world "Sade" as the new-install default. Built so that
  Sade joins without touching the first-run code (step 5).
- Mic refusal line: the board's "Peki, mikrofon kapalı." stands, but split per §63 (one line, a second small line
  apart) and with the app's "Telefonun ayarlarından" target (walk W2).
- Retry label: the board's "Tekrar dene" becomes the app's existing "Bir daha dene" (`stage.again`), one word for one
  act across the app.
- Key line: the board's "düzenlemem" becomes "yerleştirmem", the verb every native failure line already uses.

## 1. The feeling

He arrives tense and leaves lighter: something small wakes for him, shows once what it does, takes a name and a room,
and then he says one thing and sees it held.
Nothing is asked that is not needed at that moment; every no is easy and loses nothing.
The bot is calm, a little curious, never a coach: one short line per moment, no praise, no exclamation marks.

## 2. The steps

Positions: **centre** (middle of the screen), **up** (upper part, above the keyboard; the board's `UP`, about 17% of
the height), **picker top** (`NativeChoices.Picker.botTop`), **rest** (its home corner, bottom right).
**Void**: one flat dark ground, no light, no texture, no home (see 7.3). **Veil**: the stage's ground
(`Tokens.Surfaces.stageVeil`) over the home blurred by `Tokens.Blur.scrim`, as the stage and settings already do.
All new strings take keys under `firstRun.*` in `Localizable.xcstrings`, Turkish source, English beside it.

| # | Step | What he sees | Bot says (TR / EN, key) | He does | Advances | Skip | Reused |
|---|---|---|---|---|---|---|---|
| 1 | Asleep | Void. The bot alone, centre, eyes closed (two short lines), breathing slowly. No text, no sound. | nothing | touches the bot | his touch on the bot (anywhere else does nothing) | none; it is one touch | `BotView` with a new asleep pose (openness held at the closed line, blink off, slower breath); `pressTap` |
| 2 | Waking | The eyes open; the bot does not move. One word under it, large. | "Merhaba." / "Hello." (`firstRun.wake`) | nothing | by itself after `FirstRun.helloHold` (1.8 s) | a touch moves on at once | `BotView`, the bot line's large type (board: the "one" size) |
| 3 | The show | Four wordless beats on the void: (a) a spoken sentence appears in lyric type; (b) it shrinks into a thing's pill beside the bot; (c) the bot carries it up; (d) a grey sample home: placeholder bars, the row lands, the rows align, the bot goes to rest. It is visibly a sample, not his home. "Geç" small, top right. | no words. Sample text: "yarın annemi aramam lazım" / "I need to call my mom tomorrow" (`firstRun.show.said`); row "Annemi ara" · "Yarın" / "Call mom" · "Tomorrow" (`firstRun.show.thing`, `firstRun.show.when`) | watches | the fourth beat ends (about 7 s in all) | "Geç" / "Skip" (`firstRun.skip`), or a touch anywhere | lyric type (`Tokens.Stage.lyricCurrent`), the tour's carry (`tour.held`, `heldScale`), `Row` from `Home/Row.swift` for the one row, the `land` and `carry` springs |
| 4 | A name | Void. Bot up. The line under it; below, one writing line (a hairline, not a box) with the caret; the iOS keyboard. | "Bana bir isim ver." / "Give me a name." (`firstRun.name.ask`) | types a name, or nothing | Return (`.submitLabel(.return)`, not `.done`, which is system blue, walk W6). Trimmed, at most 16 characters, stored in `SettingsKey.botName`; the bot gives one small nod (`BotCue.settled`) | Return on an empty line: stays unnamed, never asked again | `SettingsKey.botName`, the 16-character cut from `BotPage` |
| 5 | The world | The void gives way to his home at full size: the new-install world, the empty clock page, the bot at picker top "at work". The picker's bottom row: step button left, the worlds' dots centre, "Tamam" right once he has swiped. The opening nudge, then after the first swipe the fullness nudge. The world's name shows for a moment after each change. | nothing (the world's name is the picker's own `world.*` string) | swipes sideways (world), drags vertically or taps the step button (fullness) | "Tamam" (`picker.done`) | swiping back to the first world and "Tamam" keeps it | `WorldPickerState` and `WorldPickerBar` unchanged except: `requiresSwipeBeforeConfirm = true` here (false in Settings, false under VoiceOver, false when fewer than two worlds exist); `HomeView.openPicker()`/`closePicker()` |
| 6 | Voice | Veil over the blurred home. Bot up. The line; lower, apart and small, the second line; two choices on one rule at the bottom. Then the iOS microphone alert, then the iOS speech recognition alert. The dim never covers the bot. | "Seni duyabilmem için mikrofona izin verir misin?" / "May I use the microphone, so I can hear you?" (`firstRun.mic.ask`). Small: "Sesin bu telefonda yazıya döner." / "Your voice turns into text on this phone." (`firstRun.mic.note`) | "Şimdi değil" / "Not now" (`firstRun.mic.notNow`) or "Olur" / "All right" (`firstRun.mic.yes`), then the system alerts | both permissions granted | "Şimdi değil", or a refusal: branch 3.1 or 3.2, whose "Atla" goes to step 7 by typing | the stage's ask choices (`StageModel` phase `.ask`, `MenuItem`, `MenuView`); `AVAudioApplication.requestRecordPermission()` and `SFSpeechRecognizer.requestAuthorization` as `AppleSpeechEngine.start()` calls them; Info.plist usage strings as they are |
| 7 | The first thing | His home in his world, the clock page, the bot at rest. One line by the bot that does not fade on the 8 s clock. He taps the bot: the normal stage, listening. | "Aklında ne var?" / "What's on your mind?" (`firstRun.first.ask`). Then the stage's own lines. | taps the bot, speaks (or types), stops | the utterance finishes (`.finish`): the Session holds it before any call, as always | none needed: the home works fully, the line just waits. Leaving the stage empty returns to this step's home | the whole stage (`StageView`, `AppModel.beginListening`), the wait phase, typing, `speech.*` notes |
| 8 | The key (only if no key is stored and the key flag is on) | The stage stays, as a veil. At the top, small, his own words as heard. Bot up. The line. One field (`sk-ant-…`) with "Yapıştır" beside it. Lower, small: "Bu telefonda kalır." and "Anahtar nedir". At the bottom: "Sonra". While the key is tested, the bot's eyes think. | "Bunu yerleştirmem için anahtarını verir misin?" / "Will you give me your key, so I can place this?" (`firstRun.key.ask`). Small: "Bu telefonda kalır." / "It stays on this phone." (`firstRun.key.note`). Link: "Anahtar nedir" / "What is a key" (`firstRun.key.what`), which opens one more small line in place: "Claude'a bağlanmamı sağlar. Anthropic'in sitesinden alınır; kullanımı ücretlidir." / "It lets me reach Claude. You get one on Anthropic's site; using it costs money." (`firstRun.key.whatLine`) and "Anahtar sayfasını aç" / "Open the key page" (`firstRun.key.open`) | pastes a key (or types it and presses Return) | on paste or Return: `saveKey` then `checkKey`. `.valid`: the held words are placed (saveKey's `retryHeld`), step 9 | "Sonra" / "Later" (`choice.later`): branch 3.5 | `AppModel.saveKey`, `checkKey`, `removeKey`, `Agent.check` (the free `GET /v1/models`), the Keychain; the field styled as `KeyPage`'s; `PasteButton` for "Yapıştır" (see 7.6); `check.*` strings |
| 9 | Handed over | The stage's heard rows, then the tour: the bot carries the row to its place on his home and comes back to rest. The clock page gives way to the home with one thing. The bot's line, once. | the agent's own line for this turn (its VOICE rules apply), shown as every turn's line | watches | the tour ends (`tour.active` becomes false): the first run is done | a touch cuts the tour, as always | the placing, heard rows, `runTour`, the bot line |
| after | The home | From the next open: the normal app. With nothing held, the clock page; the bot in its corner, silent, one blink. | nothing | | | | `ClockPage`, `HomeScreen` |

Rules that hold on every step:
- One short line per moment; a second piece of text only lower, small, apart (§63). No headline-plus-subtitle.
- No exclamation marks, no praise, no guilt, no red, no counts, no "görev".
- Every tappable answers with `pressTap` (squash and touch-down haptic, rule 4); nothing in the first run hides
  behind a hold (rule 3). The long press on the resting bot (settings) works from step 7 on, as in the app.
- The bot is one size everywhere it is not on the stage (§58: no tilt, no hands, nothing toward the viewer). On the
  stage it keeps the stage's 1.5 scale, as today.
- No new sounds. Sounds the reused stage and tour already play stay; the `held` sound does not play when step 8
  opens (it is a question, not a failure).
- The key step is removable by one flag: `NativeChoices.FirstRun.asksForKey` (true today). False: step 8 is never
  entered, the first sentence goes straight to the agent, nothing else changes. When the relay lands (ROUTE F1) the
  flag follows the transport choice: relay means false.

## 3. Every branch

**3.1 Microphone refused.** Either "Şimdi değil" (no system alert shown yet) or "İzin Verme" in the system alert.
The bot, up, on the veil: "Peki, mikrofon kapalı." / "All right, the microphone stays off." (`firstRun.mic.denied`).
Small, lower: "Telefonun ayarlarından açabilir ya da yazabilirsin." / "You can turn it on in the phone's settings, or
type." (`firstRun.denied.note`), with "Telefonun ayarlarından" as a link to `UIApplication.openSettingsURLString`
(the same `speech.settingsTarget` words and link the stage uses). Two choices: "Atla" / "Skip" (`firstRun.skipStep`)
goes to step 7, where the stage opens on the keyboard; "Bir daha dene" (`stage.again`) shows the system alert again
if iOS still allows it (status not determined), else opens the phone's settings. When he returns to the app
(`scenePhase` active) the status is read again; granted means step 6 continues by itself (to the speech alert).
Status `restricted` is treated as refused.

**3.2 Speech recognition refused** (microphone yes, recognition no). Same shape: "Peki, konuşma tanıma kapalı." /
"All right, speech recognition stays off." (`firstRun.recognition.denied`), the same small note and link, the same
two choices. "Atla" goes to step 7 by typing.

**3.3 Turkish model missing or downloading.** As soon as both permissions are granted in step 6, start the speech
model's install in the background (a new `AppleSpeechEngine.prepare()`: the locale search and
`AssetInventory` install from `start()`, without audio), so step 7 rarely waits. In step 7 the stage behaves as it
does today: downloading shows `speech.downloading` as the note and he can type meanwhile; no Turkish model
(`speech.turkishUnsupported`) or a failed install (`speech.unavailable`) opens the keyboard with that note. The typed
sentence goes on to step 8 exactly like a spoken one.

**3.4 No network at the first sentence.** Without a key the sentence never leaves the phone, so no key means step 8,
network or not. With a key (a reinstall keeps the Keychain, or the key step is off): the stage shows `failure.offline`
("Şu an bağlanamadım. Söylediğin bende; bağlanınca yerleştiririm.") with "Kapat"; the words stay in the queue and are
placed when the network returns (`NetworkWatcher` sends `.retryHeld`). The first run is done at that moment.

**3.5 No key: "Sonra".** The bot: "Olur. Söylediğin bende; anahtar gelince yerleştiririm." / "All right. I have what
you said; I'll place it once there's a key." (`firstRun.key.laterLine`). After `FirstRun.laterHold` (2.4 s) the stage
closes by itself; the home shows that line by the bot (normal line clock). His words stay in `Session.queue` with
`.noKey`, kept across launches. The first run is done. When a key is saved later (Settings › Bot › Claude anahtarı,
or "Anahtarı aç" on any later `failure.noKey`), `saveKey` sends `.retryHeld` and the words are placed with the
normal tour. Nothing new is drawn on the home for held words in this build (see 7.4).

**3.6 A wrong key.** `checkKey` returns rejected: under the field, small, `check.rejected` ("Anahtar kabul
edilmedi."); the field clears; the stored key is removed (`removeKey()`), so a bad key is never left behind; the
step stays. He pastes again or takes "Sonra". Any other check failure except offline (`check.other`) behaves the
same, without removing the key. Rule: never red, the line is the only sign.

**3.7 No network while the key is tested.** `check.offline` ("Şu an bağlanamadım; sonra tekrar sına.") under the
field for `FirstRun.lineHold` (2.4 s); the key stays saved; then as 3.4: the stage shows `failure.offline`, the words
are held, the first run is done.

**3.8 The app killed mid-run.** The persisted step (section 4) decides where it resumes:

| Killed during | Resumes at | Why |
|---|---|---|
| 1, 2, 3 | 1, asleep | the three are one short unit; the show has not been seen to its end |
| 4 | 4, empty line | a name is stored only on Return |
| 5 | 5, the picker on the world he last reached (the world is stored live) | |
| 6 | 6, but the permission status is read first: both granted goes to 7; one refused goes straight to its branch | iOS remembers the alerts |
| 7 | 7, home with the line | |
| 8 | 8 if `session.queue.waiting` holds his words; else 7 | the words were saved before the call |
| 9 | done | the turn either landed or is held and retries on `.appeared` |

**3.9 Reduce Motion.** Step 1 and 2: the eyes are open at once with the word (no opening motion), the touch still
wakes. Step 3: the four beats' end frames dissolve one into the next (`Tokens.Motion.reducedMotionFade`), no flight.
Bot moves between positions by fade, as `HomeView` already does under Reduce Motion. Step 5: no nudges (the picker
already skips them); the swipe still commits and still unlocks "Tamam". The tour follows its existing Reduce Motion
path.

**3.10 VoiceOver.** Step 1: the bot is a button labelled "Bot uyuyor" / "The bot is asleep"
(`firstRun.asleep.label`), hint "Uyandırmak için dokun" / "Touch to wake it" (`firstRun.asleep.hint`). Step 2: the
word is announced. Step 3: the frame is one element with the label "Sen söylersin; o alır, taşır ve yerine koyar." /
"You say it; it takes it, carries it and puts it in place." (`firstRun.show.label`), and "Geç" is a button; the show
waits for "Geç" instead of ending by itself. Step 4: the field's label is the bot's line. Step 5:
`requiresSwipeBeforeConfirm` is false, the dots' adjustable action changes the world (exists), "Tamam" is there from
the start. Steps 6 and 8: the line, then the choices, in reading order; the link is a separate element. Check that
no element under the veil is reachable (the blurred home is hidden from accessibility while the veil is up).

**3.11 A returning user after "Bütün verileri sil".** Erase resets the step (section 4) and the first run starts at
step 1 as soon as Settings closes: the screen goes to the void and the bot is asleep. The name is blank again, the
world is the new-install world, the key is gone (erase already deletes it). Step 6: iOS keeps permissions across the
erase, so if both are granted step 6 passes without a word; if one was refused, step 6 opens on its branch.

**3.12 An existing user updating the app** (Eren's phone). No first run. See the migration in section 4.

## 4. State

One value: `firstRun.step` in `UserDefaults.standard`, a string from
`enum FirstRunStep: String { case intro, name, world, voice, firstThing, key, done }` (`intro` covers 1 to 3; there
is no stored value for 9, which writes `done` when it ends). Add the key to `SettingsKey`. `AppModel` holds it as an
observable `firstRun: FirstRunStep` with one `advance(to:)` that stores it; the views read only that.

Absent value at launch (a migration, once): if a snapshot file exists (`store.load()` is `.loaded` or
`.notYetReadable`), write `done`, because this phone has run the app before; else write `intro`. A reinstall has no
snapshot and no defaults, so it plays the first run; the Keychain survives a reinstall, so step 8 skips itself when a
key is there.

Erase: "Bütün verileri sil" promises in its own sentence that "bu ayarlar" go too and that the app opens "ilk günkü
gibi"; today `.erase` leaves UserDefaults untouched. Make the promise true: in the `.erase` effect, remove the app's
persistent domain (`UserDefaults.standard.removePersistentDomain(forName: Bundle.main.bundleIdentifier!)`). That
clears `firstRun.step` (the next read finds no snapshot and writes `intro`), the bot's name, the world and fullness,
the speech language, sounds, haptics and the engine choice. Then set `firstRun = .intro` and `worldID` to the
new-install world in memory, so the first run starts without a relaunch.

Debug launch arguments (never stored, like `-world`): `-firstRun <intro|name|world|voice|firstThing|key|done>`
starts there; `-firstRunKeyStep NO` sets the flag off; `-permissions mic=<granted|denied|unknown>,speech=<...>`
replaces the two permission calls with a fake that answers as told (the simulator's alerts are not reliable in UI
tests). Every existing UI test's launch helper adds `-firstRun done`, including the relaunch after erase in
`DataPathsUITests`; the Gallery skips the first run.

New-install world: add, in a hand-written file (not `Generated/`), `extension WorldID { static var newInstall:
WorldID { WorldID(rawValue: "sade") ?? .stone } }` and use it as `AppModel`'s fallback where `.stone` is today and
as the picker's start in step 5. When the lead's generator adds Sade (ROUTE C4), the case exists and the first run
starts there with no change to this code; the picker lists `WorldID.allCases` in the generated order, and the lead
puts Sade first.

## 5. Not in the first run

- The notification permission (§74, reminders point 7): asked only after the first placing of a timed thing.
- His own name (§63); a suggested name for the bot (§66).
- Teaching settings, the long press, stacks, the overview, a pop, undo. The app teaches by use.
- A welcome headline, a subtitle, pages with dots, a progress count, a "skip all" button.
- Sound design for the first run (ROUTE G: later).
- The world growing with use (the board's "a detail appears" at step 9): not built anywhere yet.
- The bot's props and gestures (round 6), and in Sade the bot's colour and form (Settings › Bot, ROUTE C4).
- A visible mark on the home for held words (ROUTE B7 designs it; it applies here when it exists).
- The relay, invite tokens, accounts, payment; the privacy text and "Hakkında".
- A screen to choose the speech language.
- The agent knowing the bot's name: the name is stored but the kit does not send it yet (separate kit item, lead).
- Sample data on his home: the show's sample is drawn on the void and never enters his snapshot.

## 6. Acceptance

### 6.1 UI tests (`OffloadUITests/FirstRunUITests.swift`, simulator, `-cannedAI`, `-permissions`, typed engine)

Add to `CannedTransport`: `GET /v1/models` answers 200 without using a script round (or the `-cannedFail` failure);
`-cannedNoKey` keeps `hasKey` false so the turn ends in `.noKey` until a key is saved. Expose
`firstRun.step` through a hidden probe element (as `tour.probe`).

| Test | Proves |
|---|---|
| `testFreshRunTurkish` | `-firstRun intro`, permissions granted, `-cannedNoKey`: each step's identifier and line appear in order; a typed sentence reaches step 8; a pasted key saves, checks valid, the row lands on the home; probe reads `done` |
| `testFreshRunEnglish` | the same with `-AppleLanguages (en)`; no Turkish string on any step |
| `testWakesOnlyAtTouch` | 10 s after launch still asleep and no word; a touch elsewhere does nothing; a touch on the bot shows the word |
| `testShowSkip` | "Geç" lands on step 4; a relaunch resumes at 4 |
| `testNameStoredOrBlank` | a name shows in Settings › Bot; a blank Return leaves "Adsız" and step 5 opens |
| `testPickerTamamAfterSwipe` | "Tamam" absent until one swipe, present after; the world chosen is the stored one |
| `testMicRefused` / `testMicNotNowThenAgain` / `testRecognitionRefused` | each line and choice; "Atla" reaches step 7 with the keyboard; "Bir daha dene" after "Şimdi değil" calls the permission again |
| `testSpeechStatesAtFirstThing` | with `-speechProblem turkishUnsupported` and `downloading`, step 7 shows the note and accepts typing, then reaches step 8 |
| `testKeyLaterHoldsWords` | "Sonra": the line, the stage closes, probe `done`, the home is empty; saving a key in Settings places the thing |
| `testWrongKey` | `-cannedFail 401` on the check: `check.rejected`, field empty, no key stored, still step 8 |
| `testKeyCheckOffline` | `-cannedFail offline`: `check.offline`, then `failure.offline`, key stored, probe `done` |
| `testFirstSentenceOfflineWithKey` | key present, offline: no step 8, `failure.offline`, probe `done` |
| `testKeyFlagOff` | `-firstRunKeyStep NO`: no key step in the whole run |
| `testResumeAfterKill` | terminate at name, world, voice, firstThing, key; each relaunch resumes per 3.8 |
| `testEraseReplays` | after a done run, erase in Settings: the asleep bot at once, name blank, world the new-install one |
| `testUpdateSkips` | a snapshot present and no step stored: the home, probe `done` |

### 6.2 The cold walk

On the simulator (the "Offload Mac 18 Pro" device the scripts use), from `-firstRun intro`, once in Turkish and once
in English, a screenshot at each moment into `ios/reports/first_run_<date>/`, named `<tr|en>_<nn>_<moment>.png`:
01 asleep, 02 waking, 03a to 03d the show, 04 name, 05a picker opened, 05b after a swipe, 05c fullness stepped,
06a the ask, 06b the system alert, 06c mic refused, 06d recognition refused, 07a home with the line, 07b listening,
07c Turkish downloading, 07d Turkish missing, 08a key step, 08b "Anahtar nedir" open, 08c key rejected,
08d check offline, 08e "Sonra" line, 09a heard rows, 09b the tour mid-flight, 09c the home with the row,
10 the next open (clock page), 11 after erase (asleep again). Plus 01, 05a and 09c with Reduce Motion on.
Read every shot against section 2 before reporting: one line per moment, no clipped text, the bot never covered.
Then once on his phone, cold (erase first), when he is not testing (D49 #6), with VoiceOver on for steps 1 to 6.

## 7. Open points settled here

1. **The wordless cue while asleep.** §73 makes waking touch-only, and a stranger needs to find the touch. Default:
   every 6 s without a touch the bot takes one deeper breath; no word, no sound. It does not wake it. Reason: it
   keeps "at his touch" while showing where life is.
2. **What advances steps 2 and 3.** The board says "by itself"; default: 1.8 s for the word, about 7 s for the
   show, both constants in `NativeChoices.FirstRun`. Reason: short enough to feel like one breath, long enough to
   read one word.
3. **The void.** No record names its colour. Default: the new-install world's `palette.ink`, flat, with the light
   renderer paused. When Sade lands its token set names its own void for light and dark. Reason: the darkest
   ground of the world he will get, so the change at step 5 is the room arriving, not a theme switch.
4. **Held words on the home after "Sonra".** The board draws a raw row; the app has no such row (ROUTE B7 is open).
   Default: nothing new on the home; the bot's line carries the promise; the words are placed with a tour when a key
   arrives. Reason: no new surface before B7 designs the one mark used everywhere.
5. **Step 6 when permissions already exist** (after erase, or granted elsewhere). Default: skip silently. Reason: no
   question whose answer is known.
6. **"Yapıştır".** §65 forbids stock controls in settings, but reading the clipboard ourselves raises the system's
   paste alert. Default: SwiftUI `PasteButton` (label only, tinted with the world's accent); typing and Return also
   work. Reason: it is the system's privacy primitive, not a style choice.
7. **The key page link.** The records do not hold the exact address. Default:
   `https://platform.claude.com/settings/keys` (the docs live on that host). Open it once in Safari before shipping;
   if it does not land on the key list, use `https://console.anthropic.com/settings/keys`. Keep it as one constant in
   `NativeChoices.FirstRun`.
8. **A wrong key is removed.** Default: yes (3.6). Reason: a stored bad key turns every later turn into a failure
   line; an empty slot keeps "Sonra" honest.
9. **When the first run counts as done.** Default: the first tour ends, or "Sonra" is taken, or the first sentence
   is held offline. Reason: from there the app is his and every later path is the normal one.
10. **The speech language on a new install.** Today it defaults to Turkish whatever the phone's language. Default:
    when `firstRun` starts at `intro` and `settings.speechLanguage` is unset, set it from the app's display language
    (an English display means `en-US`, anything else `tr-TR`). Reason: an English-language stranger would otherwise meet "no Turkish
    model" on the first sentence.
11. **Erase clears every stored setting.** Default: yes, the whole defaults domain (section 4). Reason: the erase
    sentence already promises it, and the replayed first run needs a clean name and world.
12. **Strings.** Every Turkish and English line in sections 2 and 3 is final unless the Mac finds it clipped at the
    largest text size; then shorten the English first, keep the Turkish, and say so in the report.
