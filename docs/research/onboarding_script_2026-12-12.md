# The first run, step by step: a script with times

From T132 (#2 to #8, verbatim in `docs/eren/LEDGER.md`). ROUTE row 29. A script only: no code. A playing sketch is
drawn from it (section 7) before anything native changes. Read with `docs/handoff/first_run_native.md` (what is built)
and DL §63, §66, §73, §74, §85, §86, §94, §96.

## 1. What is wrong today

From `ios/reports/first_run_2026-12-10/` (tr_ and en_ in step order) and `ios/Offload/Offload/FirstRun/FirstRunView.swift`,
`FirstRun.swift`, `AppModel.swift`.

1. **Asleep (tr_01).** A bot alone on the void, eyes squeezed by a scale in code (T132 #1). Nothing says the screen is
   to be touched. `touchedElsewhere()` ignores a touch anywhere but the bot when asleep, so a first user who taps the
   empty screen gets nothing back. The only cue is a deeper breath every 6 s (`asleepCue`), which reads as idle.
2. **Waking (tr_02).** "Merhaba." for 1.8 s (`helloHold`), then straight into the show. Fine in itself.
3. **The show (tr_03).** Four wordless beats of 1.75 s each (`showBeat`): a sentence, a pill, a carry, then a grey
   sample home with placeholder bars where "Annemi ara" lands. This is the "completely full page" he named (T132 #6).
   It explains nothing in words, is too fast to follow (the same fault as §94), and "Geç" at the top right invites
   him to skip the only explanation there is.
4. **Name (tr_04).** "Bana bir isim ver." over a hairline (`Rectangle ... frame(height: 1)`, the "writing line"). He
   called it very bad (T132 #4). Return saves and leaves at once: the name is never said back, never confirmed, and
   the run never uses it again.
5. **World (tr_05a/b).** The picker opens over an empty clock page, so a swipe changes only a texture and a clock.
   No line says what the step is or how to use it; the nudge is the only teacher.
6. **Microphone (tr_06a).** Asked on a veil before he has said or wanted to say anything: a permission out of context.
7. **First thing (tr_07a/b).** "Aklında ne var?" in a bubble by the bot. Nothing says that the bot is what you touch.
   A first user must invent a sentence on the spot.
8. **Key (tr_08a/b).** His very first sentence is stopped by a technical paste field (`sk-ant-…`). The first time he
   gives something, he gets a question back instead of seeing it held.
9. **Home after (tr_09c).** One row under "BUGÜN", with "Yarın hafif." / "Bugün saatli bir şey yok." and an empty
   "TESLİMLER 0" / "Bu hafta teslim yok." above it: a headline-plus-subtitle, a count of zero, and an empty section on
   a home that holds one thing. The bot's "Bugüne koydum." says where, not why. The show had said "yarın"; the row
   says today.

Root: the run *shows* a sample and *asks* for things (permission, key) before it ever *does* something real for him.
Nothing he gives is used where he can see it.

## 2. The feeling

Something small wakes for you, takes the first thing out of your hands, and tells you plainly where it put it.
You leave knowing the one move (tell it) and trusting that it holds.

## 3. The script

### Two orders considered

- **A (today's spine, §63):** wake, name, world, permissions, first thing. The world is chosen on an empty page and
  both permissions come before anything is held. Rejected: it asks before it gives.
- **B (things first):** wake, first thing at once, then name and world. Fastest to value, but a nameless stranger
  takes his things before it has said what it is.
- **Merged (below):** wake, what it is in one line, a name confirmed, an *empty* home, two things placed by button
  with the bot saying where and why, the notification question right after the timed one lands, the world chosen on
  his real home with his own two things in it, speaking offered last. This follows "it explains its job while doing
  it", asks each permission at the moment it has a reason, and needs no model and no network until beat 11.

As a first-time user who knows nothing: I see a sleeping ball and do not know what to do (so beat 1 shows me, and a
touch anywhere is answered). I do not know why to name it (so it says what it is first). I do not want to make up a
task (so I pick one). I do not know where things go (so it tells me, twice, for two kinds). I do not know I can talk
to it (so the last beat shows me the one move).

### Timing rules for every beat

- **Line hold:** `max(2.0, 0.9 + 0.055 × characters)` s, at most 4.0 s, counted from the end of the line's entrance
  (fade 0.3 s). A tap anywhere ends an auto line early, but only after it has been visible 0.8 s.
- **Waits:** a beat with a choice or a field waits for him without limit; nothing times out a question.
- **Placing** reuses the turn (§94, §96): carry about 1.1 s, the piece grows from the bot's side (0.35 s), the bot
  never covers it, the placed glow 4.2 s. The bot's line appears as the piece settles.
- Lines are the bot's own line style. One line per moment; a second text only lower, small, apart (§63).

| # | On screen | Bot's line (TR / EN) | He can | What happens | Time budget | Bot's body |
|---|---|---|---|---|---|---|
| 1 | Void, the bot asleep at centre (closed eyes from the T132 #1 study). Nothing else. | none | touch the bot; touch elsewhere | Bot: beat 2. Elsewhere, first time: the bot looks toward the touch with eyes half open (0.6 s), closes them, the ring plays on the bot and the hint line appears at once. Elsewhere, second time: wakes as if the bot was touched (never two dead taps). | Fade in 0.6 s. At **5 s** untouched: the touch ring, a thin circle growing from the bot's centre to 1.6× its size and fading (0.9 s), repeated every 6 s with the deep breath. At **15 s**: the hint line under the bot, second tone, small: "Uyandırmak için ona dokun." / "Touch it to wake it." It stays until the touch. | breath; look (half-open) toward a stray touch |
| 2 | The eyes open; under it, large. | "Merhaba." / "Hello." | nothing (a tap moves on) | auto to 3 | selection haptic once (§85). Eyes open 0.5 s, line at 0.5 s, holds 1.6 s: next at **2.4 s**. | eyes open, one blink, then look at him |
| 3 | The bot rises to "up" (17 %). One line under it. | "Aklındakileri bana söylersin; ben yerleştirip tutarım." / "You tell me what's on your mind; I put it in place and hold it." | nothing (a tap moves on) | auto to 4 | rise 0.6 s spring; line holds 3.9 s: next at **4.8 s**. | settle on arrival, look at him |
| 4 | The line; under it the **name plate**: a plate of the app's control surface (`Tokens.Surfaces.ctl`, as the key field), 260 pt wide, 56 pt high, rounded, text centred in the bot-line size, placeholder in the third tone, caret in the accent. Keyboard up. Lower, small, apart: "Sonra" as a choice. | "Bana bir isim ver." / "Give me a name." | type (16 characters at most); Return; "Sonra" | Return with text: beat 5. Return empty or "Sonra": beat 5b. | plate fades in 0.3 s after the line; keyboard 0.35 s (system). Waits. | look down at the plate while he types; a small nod at each first letter is too much: none |
| 5 | The keyboard drops; the name stays in the plate, which loses its caret. Two choices at the bottom. | "Ben {Ad}." / "I'm {Name}." | "Tamam" (lit) / "Değiştir" | "Tamam": stored in `SettingsKey.botName`, beat 6. "Değiştir": back to 4 with the name in the plate, caret at its end. | keyboard 0.35 s, nod 0.8 s, line at 0.4 s. Waits. | nod as the name settles (`BotCue.nod`) |
| 5b | (unnamed) | "Olur. Ayarlardan sonra da verebilirsin." / "All right. You can give one later in Settings." | a tap moves on | auto to 6 | holds 2.6 s | look at him |
| 6 | The void opens into **his empty home**: the new-install world's light rises from below, the clock page (§66) as it is, nothing else. The bot flies from "up" to its corner. | "Burası senin sayfan. Şimdilik boş." / "This is your page. Empty for now." | a tap moves on | auto to 7 | light 0.8 s; flight 0.7 s (starts at 0.3 s); line at 1.0 s, holds 2.4 s: next at **3.4 s**. | antic, flight, settle in the corner |
| 7 | The talk's choice style: the home dims and blurs lightly, two large options appear (as the stage's ask choices). | "İlk şeyi birlikte koyalım. Hangisi?" / "Let's put the first thing here together. Which one?" | "Akşam 7'de annemi ara" / "Call mom at 7 tonight"; "Yarın öğlen bir arkadaşına yaz" / "Write to a friend tomorrow at noon" | The chosen option stays, the other fades (0.3 s); the blur lifts with the home already in place (§94 item 2); the bot carries it to the day line at its hour and it lands with the glow. Then the line of 7b. | options enter 0.4 s after the line; waits. After the tap: 0.3 + carry 1.1 + grow 0.35 s. | look at the options; antic, tour carry, placed glow |
| 7b | His home with one thing on today's (or tomorrow's) line, glowing. | Today: "Saati var; bugünün çizgisine, 19:00'a koydum." / "It has a time, so I put it on today's line, at 7 PM." Tomorrow: "Saati var; yarının çizgisine, 12:00'ye koydum." / "It has a time, so I put it on tomorrow's line, at noon." | "Geri al" (the normal undo, under the line) | Undo: the piece leaves, back to 7. | line as the piece settles, holds 3.2 s; the glow keeps its 4.2 s. | look at the piece, then at him |
| 8 | The notification question, as the app's own ask (`notify.ask`), small note apart under it. Then iOS's alert. | "Saati gelince sana haber vereyim mi?" / "Shall I tell you when it is time?" Note: "{saat}'te, bir kez." / "At {time}, once." | "Ver" / "Verme" | "Ver": iOS alert; allowed: reminders on (§74), line "Tamam, {saat}'te haber veririm." / "All right, I'll tell you at {time}."; refused in iOS or "Verme": `notify.refused` "Tamam, haber vermem; hepsi burada duruyor." Already decided on this phone: beat skipped silently. | starts when 7b's line ends. Waits. Answer line holds 2.6 s. | look at him; nod on "Ver" |
| 9 | The talk's choice style again; the first thing stays visible above the dim. | "Bir de günü olmayan bir şey koyalım mı?" / "Shall we put one with no day, too?" | "Bir ara yürüyüşe çık" / "Go for a walk sometime"; "Bir ara fotoğrafları yedekle" / "Back up the photos sometime"; small, apart: "Gerek yok" / "No need" | An option: lands in "Bekleyenler", then 9b. "Gerek yok": beat 10. | as 7 | as 7 |
| 9b | Two things: one on the day line, one under "Bekleyenler". | "Bunun günü yok; unutulmasın diye burada tutuyorum." / "This has no day; I keep it here so it isn't lost." | "Geri al" | as 7b | holds 3.2 s | look at the piece, then at him |
| 10 | The world picker (§65 to §67) over **his** home with his things. The bot at picker top. One line, small, near the bottom row until his first swipe. | "Sayfanın havasını seç: yana kaydır." / "Pick your page's look: swipe sideways." | swipe sideways; tap the step button; "Tamam" (appears after one swipe) | Each swipe changes the world under his things; "Tamam" closes the picker. | picker opens 0.5 s; the nudge to the neighbour and back 0.9 s (exists); line fades out 0.3 s at the first swipe. Waits. | look toward the swipe; at work pose as the picker has today |
| 11 | His home in his world, bot in its corner. The touch ring plays on the bot (the same ring as beat 1: the same move). Small, apart: "Sonra" as a choice. | "Bundan sonra seçmen gerekmez; bana dokun, söyle." / "From now on you don't need to pick; touch me and say it." | touch the bot; "Sonra" | Touch: the mic veil (`firstRun.mic.ask` and its note; then iOS alerts), then the normal stage, listening. His first spoken thing runs as any turn; without a key, the key step (today's beat 8) appears only now. "Sonra", or no touch for 10 s: beat 12. | line at 0.5 s after the picker closes; ring at 1.2 s and every 6 s. Waits up to 10 s. | look at him; settle when the ring plays |
| 12 | The home, resting: his one or two things, the day line, no sample. | "Aklına geleni söyle, unut. Ben tutuyorum." / "Say what's on your mind, then forget it. I'm holding it." | anything: the app is normal | The first run is stored as done when this line appears (or when his first turn in beat 11 ends; then this line follows that turn's line once). | normal line clock (8 s, sideways leave) | one blink, then at rest |

**Choice options.** They are computed from the clock when beat 7 opens and never change while shown. After 18:30 the
first reads "Yarın akşam 7'de annemi ara" / "Call mom tomorrow at 7 PM". The pieces are plain things in "Kendim"
(all in Kendim), with exactly the facts the option names: nothing invented (§71). English times follow the
phone's 12/24-hour format.

## 4. Total time

| Beat | Fast (taps on as soon as allowed) | Slow (lets every line run, hesitates) |
|---|---|---|
| 1 asleep | 1.6 s | 16 s (waits past the hint) |
| 2 waking | 1.0 | 2.4 |
| 3 what it is | 1.4 | 4.8 |
| 4 name | 4.0 | 15 |
| 5 confirm | 1.5 | 4 |
| 6 empty home | 1.8 | 3.4 |
| 7 + 7b first thing | 2 + 1.75 + 1.5 = 5.3 | 6 + 1.75 + 3.2 = 11 |
| 8 notifications | 1.5 + 1.5 + 1.0 = 4 | 4 + 4 + 2.6 = 10.6 |
| 9 + 9b second thing | 5.3 | 11 |
| 10 world | 4 | 20 |
| 11 speak (taken later) | 1.5 ("Sonra") | 10 (waits out) |
| **Total** | **about 31 s** | **about 1 min 48 s** |

Trying to speak in beat 11 adds about 20 s (mic alerts 6, speaking 6, the turn 3, the hold 3 to 4), and the key step
when there is no key. Beats that can be passed: 3 (tap), 5 (by "Sonra" in 4, giving 5b), 8 (gone when iOS has an
answer already), 9 ("Gerek yok"), 11 ("Sonra"). There is no "skip all" and no show to skip.

## 5. What his inputs feed

- **The bot's name:** said back in beat 5; sent to the agent at each conversation (§86); the title of every reminder
  and ask notification (`reminderTitle`); the name line in Settings; the bot's VoiceOver label ("{Ad}, dokun ve
  konuş"). Nothing else.
- **The two things:** his real data, placed through the Session with the normal undo; they are what the home shows
  and what the first reminder fires on. He can close or drop them like any thing.
- **The world:** the home's world from then on (stored live, as today); Settings › world opens the same picker.
- **Notifications:** turn reminders on (§74); asked once ever (`reminders.asked`).
- **Microphone and speech recognition:** asked only when he touches the bot to speak; refused means typing.
- Collected and not used: nothing. His own name is still never asked (§63).

## 6. Edge cases

- **Closed midway.** Stored steps become: `intro` (1 to 3), `name` (4, 5), `firstThing` (6, 7), `notify` (8),
  `second` (9), `world` (10), `speak` (11), `done`. Killed during 1 to 3: back to asleep. 4/5: the empty plate (a
  name is stored only on "Tamam"). 6/7: the empty home at 7's question. After a thing has landed, it is his data and
  stays; resume at the next stored step with the home as it is (if 7 had landed but 8 was not answered, 8 asks).
  10: the picker on the world he last reached. 11: the home with 11's line. A turn running in 11: as any turn.
- **Microphone or recognition refused** (beat 11): today's branches 3.1/3.2 (`firstRun.mic.denied`, the note with
  the settings link, "Atla" / "Bir daha dene"); "Atla" opens the stage on the keyboard; leaving it gives beat 12.
- **No key, no network.** Beats 1 to 10 need no model and no network: every line is canned, every placing is local.
  Only beat 11's spoken turn reaches the model. No key: today's key step, now at that moment only, with "Sonra"
  keeping his words held (3.5). No network: `failure.offline`, the words held and placed later (3.4).
- **Reduce Motion.** The ring becomes a soft opacity pulse on the bot, no growth; the hint line comes at 5 s instead
  of 15 s. Eyes open with no motion. Void to home: a cross-fade (0.4 s). The bot moves by fade. Placing: the piece
  and its mark appear in place (§94). Picker: no nudge; the swipe still unlocks "Tamam".
- **VoiceOver.** The sleeping bot is a button ("Bot uyuyor", hint "Uyandırmak için dokun"). Auto beats do not
  advance by time: each line is announced and the screen is one element "Devam" / "Continue". The plate's label is
  the bot's line. Choices are buttons in reading order. A placing is announced: "Annemi ara, bugün 19:00. Yerine
  kondu." / "Call mom, today 7 PM. Placed." Picker: the dots' adjustable action, "Tamam" there from the start.
- **Large text.** Lines follow the system size up to the cap (§88) and wrap to three lines at most; holds use the
  same characters, so they do not change. Two choices that do not fit one row stack, the lit one lowest. The plate
  grows in height, never truncates the name.
- **English.** Every line above has its English; options use the phone's time format; "Kendim" and "Bekleyenler" are
  the app's existing English names. The hint and the speak line say "touch", never "tap here".
- **After "Bütün verileri sil".** The run starts at beat 1 again (§73); beat 8 and the mic alerts skip themselves if
  iOS already has his answer.

## 7. Before building

**Draw first (one playing sketch, the whole run on the clock, §59 skeleton form then the look; motion goes to him
playing, never as stills, T130):**
1. Asleep: the closed eyes (from the T132 #1 study), the touch ring at 5 s, the half-open look at a stray touch, the
   hint at 15 s.
2. The name plate and its confirmation ("Ben {Ad}." with "Tamam" / "Değiştir"), with the keyboard.
3. The void opening into the empty home: the light rising and the bot's flight to its corner.
4. Beat 7 whole: the choices on the light blur, the pick, the carry to the day line, the line of where and why.
5. Beat 9 beside it: the second thing landing in "Bekleyenler" with the first still visible.
6. Beat 11: the same ring on the resting bot, and the end home.

**The app needs, not there yet:** a local placing path (a fixed `add` applied through the Session, with tour, glow
and undo, no request); the options computed from the clock; the touch ring; the plate field; the new stored steps;
the hold rule; the first run's notification ask with its "{saat}'te, bir kez." note; the half-open look; the bot's
name in its VoiceOver label; the show (`FirstRunShow`) and the early mic veil removed. The home after the run must
not show an empty "TESLİMLER 0" section or a headline-plus-subtitle pair (row 9 of section 1; a home fix, not a
first-run one). **Decision to record:** §74 says the notification question is "never at first run"; this script
asks it inside the run because the first timed thing is placed there, which is §74's own trigger.

## 8. For Eren

1. §63 recorded the order "name, world, then things". Here the world is chosen last, over his own two things, so a
   swipe changes something he recognises. Does the world belong before the first things or after them?
2. The name: does the bot say it back and wait for "Tamam" / "Değiştir" (as written), or say "Ben {Ad}." and move on
   by itself after two seconds?


## Addendum (2026-12-12, T134, DL §100)

He approved the concept after playing the sketch. The options were changed at his word: each is a thing anyone may really want to do, nothing false even as a sample. First thing: "Akşam 7'de annemi ara" (kept, his favourite) or "Yarın öğlen bir arkadaşına yaz". No-day thing: "Bir ara yürüyüşe çık" or "Bir ara fotoğrafları yedekle". The bot's line stays beside the placed piece during the run (the sketch's way). The sketch page still shows the old options.
