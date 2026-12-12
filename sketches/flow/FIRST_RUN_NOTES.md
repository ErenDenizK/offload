# First run: a playing sketch (`first_run.html`)

Brief: `docs/research/onboarding_script_2026-12-12.md` (DL §98). Feeling: something small wakes for you, takes the
first thing out of your hands, and tells you plainly where it put it.

Open `first_run.html` from disk (no network). The phone is 393 × 852 pt. The test bench beside it (dashed, monospace)
shows the beat and its name, the running clock, the script's budget, play-by-itself (fast and slow, with the total
at the end), restart, jump to a beat, half speed and Reduce Motion. The Turkish notes view is under the bench.
`?t=HH:MM` fixes the fake clock (after 18:30 the first option becomes "Yarın akşam 7'de annemi ara").

## What is drawn

| Beat | Drawn |
|---|---|
| 1 | Void (Erik ink), bot asleep at centre. Closed eyes are one soft downward arc in `closedEye()` (its own path, crossing to the open ellipse near shut, so the T132 #1 study can replace it). Ring at 5 s and every 6 s with a deeper breath; hint at 15 s. First stray touch: half-open look toward it for 0.6 s, then shut, ring and hint at once; second stray touch wakes it. |
| 2 | Eyes open (0.5 s, a small stretch), "Merhaba." under it at 0.5 s, one blink. |
| 3 | Rise to 17 % on a spring, the line under it. |
| 4 | Name plate: `--ctl` surface, 260 × 56, radius 22, centred 20 pt text, accent caret, a real `<input>` (16 characters); "Sonra" below, small. Return / Enter submits; empty → 5b. |
| 5 | Plate loses its caret, nod, "Ben {Ad}." at 0.4 s, "Değiştir" / "Tamam" (lit, cream) at the bottom. "Değiştir" returns to 4 with the name and the caret at its end. |
| 5b | "Olur. Ayarlardan sonra da verebilirsin." |
| 6 | The void lifts from below (a moving mask, 0.8 s), revealing the Erik clock page (date line, clock). The bot antic, flies to its corner, the line in the home's pill. |
| 7 / 9 | The home dims and blurs (6 px); question large on the left; two big option plates; in 9 the first thing stays above the veil and "Gerek yok" sits small under the options. |
| placing | Other option fades (0.3 s); the bot darts to the chosen option and it folds into a chip in its hand (0.3 to 0.75 s); the blur lifts; bot and chip travel to the place (to 1.4 s); the bot stops below the piece's trailing end, never on it; the piece grows from that corner (scale 0.6 → 1 with a fade, 0.35 s) and glows for 4.2 s (a light wash, a cream rim and a warm outer glow); the line appears beside the bot as it settles; "Geri al" under the line. |
| 8 | The app's own ask with the note "19:00'da, bir kez."; "Verme" / "Ver"; on "Ver" a neutral grey box labelled as the system's placeholder ("İzin Verme" / "İzin Ver"); the answer line in the pill. |
| 10 | Picker over his home: the bot at the top right, the world strip follows the finger (rubber band at the ends), the colours of plates, text, bot and buttons are mixed live between worlds, nudge to the neighbour and back on opening, line near the bottom row until the first swipe, then "Tamam". Step button at the left, dots and world name in the centre. |
| 11 | Corner bot, the line, the same ring at 1.2 s and every 6 s, "Sonra" small at the bottom left. Touching the bot opens a grey placeholder for the mic veil and the system alerts; "Devam" or "Sonra" or 10 s → 12. |
| 12 | The resting home, its line for 8 s, then it leaves sideways. The total is stored when this line appears. |

Worlds: Erik ve kayısı, Lagün, Derin deniz (the handed-over stone and water stops; tokens from
`sketches/worlds/round4_src/worlds.js`, Derin derived with `gallery_src/color.js`; the Derin bot's hi/lo are
mine). The world's light is CSS gradients, not the GL light.

## Where the sketch departs from the script, and why

1. **The hold rule wins over the table's numbers.** The rule `max(2.0, 0.9 + 0.055 × chars)` (max 4) is the floor of
   every auto line. The table's holds for beat 2 (1.6 s), 5b (2.6), 6 (2.4) and 7b (3.2) are below their own rule
   (2.0, 3.05, 2.77, 3.38), so beat 2 measures 2.8 s slow / 1.3 s fast instead of 2.4 / 1.0.
2. **The bot speaks beside the piece while placing**, not from its corner: below the piece's trailing end, with the
   line to its left. There is no room beside a full-width plate and above it sits the section label. The line moves
   back to the corner from beat 8. This is the question for Eren.
3. **"The day line"** is drawn as the home's section ("BUGÜN" / "YARIN") with the piece and its hour, not the
   skeleton's 13.5 pt `.o-day` text line: a text line cannot carry the §94 glow.
4. **The clock page keeps the clock in the upper half** (layout A position), not §73's lower layout B, so the things
   can sit below it. "· Bugün açık." stays on the date line only while nothing is timed today.
5. **Questions (7, 8, 9) use the stage's ask style on the home** (question top-left, options below, bot in its
   corner); statements use the home's pill.
6. **No placeholder in the name plate**: the script names its colour but not its words.
7. **Suffixes:** "{saat}'te" is written "19:00'da" / "10:00'da" (both read "dokuz-da", "on-da").
8. **The fullness step button** changes only the world light's strength (one stop per world here).
9. **Beat 11's touch** shows a placeholder for the mic veil, the system alerts and the spoken turn; none is drawn.
10. **No haptics and no sound** in a browser.

## Measured (headless Chromium, the page's own sim clock)

Play by itself (auto driver, script paces):

| Beat | Fast | Script fast | Slow | Script slow |
|---|---|---|---|---|
| 1 asleep | 1.6 | 1.6 | 16.0 | 16 |
| 2 waking | 1.3 | 1.0 | 2.8 | 2.4 |
| 3 what it is | 1.4 | 1.4 | 4.8 | 4.8 |
| 4 name | 4.0 | 4.0 | 15.0 | 15 |
| 5 confirm | 1.5 | 1.5 | 4.0 | 4 |
| 6 empty home | 1.8 | 1.8 | 4.1 | 3.4 |
| 7 + 7b | 3.8 + 0.8 | 5.3 | 7.8 + 3.7 | 11 |
| 8 notifications | 4.1 | 4 | 11.2 | 10.6 |
| 9 + 9b | 3.8 + 0.8 | 5.3 | 7.8 + 4.0 | 11 |
| 10 world | 4.5 | 4 | 20.5 | 20 |
| 11 speak (taken later) | 1.5 | 1.5 | 10.5 | 10 |
| **Total (to beat 12's line)** | **31.2 s** | about 31 s | **112.4 s** | about 108 s |

Beat 7's time includes the pick and the 1.75 s placing; 7b is the line until the next beat. The slow path is 4 s
over the script, all from the hold rule (item 1) and beat 11's 10 s counted from its line at 0.5 s.

Real clicks and typing (`test_first_run.js real`): the whole run at 1280 × 940 and at 390 × 844 including a stray
touch, "Değiştir", "Geri al" in 9b and a mouse swipe in the picker: 27.4 s and 27.6 s; every beat reached; every line
that left by time held at least 0.3 s + its rule, every line tapped away had been visible at least 0.8 s; no
overlap or clipping among visible elements (bot included) at each rest state; no horizontal scroll; console clean.

## What a native build needs

- The beat machine with its stored steps (`intro`, `name`, `firstThing`, `notify`, `second`, `world`, `speak`,
  `done`) and the hold rule as one function; "tap ends a line after 0.8 s".
- `closedEye` as a separate shape in the bot's eye renderer (and the half-open look at 0.45).
- The touch ring (and the Reduce Motion opacity pulse); the hint at 15 s (5 s with Reduce Motion).
- The plate field (`Tokens.Surfaces.ctl`, 260 × 56) with confirm and change; the name in reminders and VoiceOver.
- A local placing path through the Session (fixed `add`, tour, glow, undo, no request), with the bot stopping below
  the piece's trailing end at about 0.9 × rest size and the chip carried in hand.
- Options from the clock at beat 7 open; the notification ask with its note; the picker over the real home with
  "Tamam" after the first swipe; the void-to-home reveal from below (Reduce Motion: cross-fade 0.4 s).
- The home must not show "TESLİMLER 0" or a headline-plus-subtitle pair.

Files: `first_run.html`, `test_first_run.js` (`node sketches/flow/test_first_run.js [shots|real|auto|all]`),
frames in `shots/first_run_*.png`, numbers in `shots/first_run_results.json`.
