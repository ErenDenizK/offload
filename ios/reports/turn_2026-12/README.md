# A turn, phase by phase (simulator, 2026-12-11)

Asked by the lead after Eren's report from the phone (fd75285): "only the thinking part shows; nothing readable at
the top during a turn; the bot deals the things out too fast to follow". Nothing was changed; this is the measurement.

**Setup.** Head cdb5a6a (the same build as on his phone since 2026-12-11), own simulator (iPhone 18 Pro, iOS 26),
Debug, `-resetSample light -stillLight`, Turkish, the water world of the sample. Canned answers with `-cannedDelay 2`
(a realistic 2 s wait per model call), words typed by `-autoSay`. Recorded with `simctl io recordVideo`, frames with
ffmpeg. Relations off, memory and thinking props on (debug defaults, as on his phone).

**Clock.** t = 0 is the end of his speech on screen: the frame where the keyboard leaves (`finishListening`). Visual
times are read from the 100 ms strips (±0.1 s). The devlog column is the app's own event clock, measured from its
`speech-end` event. The app draws about 0.3–0.4 s after the event, so visual times run about that much later than the
devlog times.

## Files

- `<turn>_100ms_N.jpg`: every 100 ms, from the end of his speech to rest. The labels on the frames count from the
  `speech-end` event, so subtract 0.4 s (one, three) or 0.3 s (proposal, quiet) to get the t used below.
- `<turn>_tour33ms_N.jpg`: every 33 ms across the tour (devlog `tour-start` − 0.1 s to `tour-end` + 0.5 s).
- `one_glow_5.8_6.0_6.4_7.0.png`: the new row at full size, from just before it lands until 1.2 s after.
- Turns:
  - `one`: "süt al" → add + say.
  - `three`: "süt al faturayı öde annemi ara" → three adds + say.
  - `proposal`: "bugün 13'te sinema" → an add held for consent (a fixed entry that overlaps), then `propose` with a
    line. That is two model calls, so 2 × 2 s.
  - `quiet`: "süt al" → add alone, no say. This is the quiet-end path.

## Phases (t in seconds, visual)

| Phase | one | three | proposal | quiet |
|---|---|---|---|---|
| His words on the stage, dim grey, beside the bot (about 36 % down the screen) | 0.0 → 2.3 | 0.0 → 2.3 | 0.0 → 4.2 | 0.0 → 2.1 |
| The cloud over the bot: first puff → full → gone | 1.0 → 1.4 → 2.2 | 1.1 → 1.5 → 2.2 | 1.0 → 1.4 → 4.2 | 1.0 → 1.4 → 2.1 |
| The bot's line + the change card (his words turn bright) | 2.3 → 3.5 (1.2 s) | 2.3 → 3.8 (1.5 s) | 4.2, stays (card: line, reasons, Evet/Hayır) | 2.1 → 3.5 ("Ekledim.", the app's own line) |
| The stage leaving (blur lifts, home sharp) | 3.5 → 4.0 | 3.8 → 4.1 | — | 3.5 → 3.9 |
| The home shown from its top (the summary, deadlines) | 4.0 → 4.5 | 4.1 → 4.7 | — | similar |
| The page scrolls down to the new row in one move | 4.5 → 5.0 (0.5 s) | 4.7 → 5.2 (0.5 s) | — | similar |
| The tour: the bot flies to the row; the row lands | lands 5.3 | row 1 lands 5.7, row 2 lands 6.8, row 3 lands about 7.9 | — | 1 row |
| Tour visit per row (devlog `tour-visit` spacing) | 1.2 s | 1.11, 1.14, 1.24 s | — | 1.3 s |
| Placed glow (fill on the leading side, token 4.2 s) | 5.3 → about 9.1 | each row 4.2 s from its landing | — | same |
| The bot back at rest, bottom right | 6.0 | about 8.5 | stays on the stage | similar |
| Undo bar "Geri al · Sütü ekledim." | 6.5 → | | — | |
| Buttons become live | — | — | 5.1 (dim from 4.2 to 5.1) | — |

The devlog for the same turns (seconds after `speech-end`):

| Event | one | three | proposal | quiet |
|---|---|---|---|---|
| turn-shown | 2.17 | 2.19 | 4.17 | 3.07 |
| tour-start | 3.69 | 3.92 | — | 4.88 |
| tour-visit n1 / n2 / n3 | 4.58 | 4.79 / 5.90 / 7.05 | — | 5.75 |
| tour-end | 5.80 | 8.29 | — | 7.03 |

## What is drawn at the very top of the screen during the turn

Nothing he can read. From the end of his speech until the stage leaves, the top third of the screen shows the world
only (the water texture under the status bar). The stage puts the bot and his words at about 36 % of the height, with
the line and the card below them, and the blurred home behind.

The only text that reaches the top is the home itself, after the stage has left:

- for about half a second, the home shows from its top (date, summary line, deadlines);
- then a 0.5 s scroll takes it straight down to the new rows;
- so during the tour the top of the screen shows rows above the new one, not anything about the turn.

## Simulator run vs his phone build (both cdb5a6a, Debug)

- **His words while he speaks:** on the phone (voice) his words stream onto the stage as he talks. Here they are
  typed, so they appear only at the end. After the end of his speech the two paths are the same.
- **Rung d (early send):**
  - On the phone with voice, a turn may leave before he ends, once his last partial has held for 700 ms with four or
    more words. The answer can then arrive sooner after his last word, and the cloud (first puff at about 1.0 s) may
    show briefly or not at all.
  - The typed path here does not send early.
  - Rung d does not cut the stage's hold: line + card stay heardHold 1.3 s + 0.09 s per row (seen: 1.2–1.5 s).
- **Quiet end:** does not remove the line. When the model sends acting tools alone, the app shows its own line
  ("Ekledim.", `quiet` turn) for the same hold.
- **Real model wait:** here 2 s per call. On the phone, the real wait sets how long the cloud stays. Everything after
  turn-shown is the app's own timing, so it is the same on the phone.
- **Reduce Motion:** off here; his phone's setting is unknown to me.
- **Light:** `-stillLight` here (the light does not move); on the phone it moves. This does not affect the timings.
- **Thinking props:** on in both (debug default). **Relations:** off in both.

## Notes from the frames (no change made)

- The bot's line and the card are readable for 1.2–1.5 s before the stage leaves. After that, the home shows from its
  top for about half a second, then a 0.5 s scroll goes straight to the new rows. To someone watching, the line ends
  and the page jumps.
- In `three`, the rows land 1.1 s apart, each while the previous row's glow is still at full strength.
- In `proposal`, the reasons under the line ("Dönem projesi günlere yeniden yayılır", "Sinema eklenir") are set in
  the same size and colour as the line, with no break. They read as one paragraph with the question.
