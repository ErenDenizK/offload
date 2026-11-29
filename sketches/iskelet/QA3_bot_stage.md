# QA3 bot and stage audit (snapshot .qa3/snapshot.html)

Method: Playwright, every-frame sampler (rAF timestamp, position read after the frame's callbacks), widths 390 (matrix), 360/430 (pop bubble only), software GL. Scripts: `.qa3/bot/`, raw results `.qa3/results/`, shots `.qa3/shots/`. Raw fps is not reported. Not run for lack of time: reduced-motion matrix (only 35 s eyes check), 360/430 for stage and tour, rAF-per-second at rest, tab-hide of the stage, tour scen4 (killed, no results), bubble-over-pop at the very bottom with packed load beyond the 36 cases per width.

## Findings by root cause

### A. The stage's scene animation is not retargetable (cut on interrupt) , HIGH
`sceneChange` runs WAAPI keyframes from fixed 0 or 1 (`opacity 0->1` open, `1->0` close). A tap that reverses it mid-way starts from the fixed end, not from the current value.
- Steps: tap bot, tap bot again 120 ms later. Stage opacity 0.544 before the second tap, 1.0 two frames after (`shots/cut-1-before-close-tap.png`, `cut-2-after-close-tap.png`). Seen in 4/4 configs at 25 % open; close then reopen mid-close: 0 -> 0.43. Rapid taps (6 at 110 ms, 8 at 50 ms): steps 0.43->1, 0.64->1, 0.59->0, 0.21->1 per frame, up to 9 per run. The veil (blur plus dim over the home) snaps with it: this is the "background cuts".
- Not seen: any canvas resize or clear, home filter/opacity change, bg opacity change, veil blur value change (all constant) in any stage scenario. Uninterrupted open/close is smooth.

### B. `data-bot-behind` is never cleared when the stage interrupts a pop opening , HIGH (the "squeezed behind the speech box")
`openPop` clears the flag only `if (g === S.gen)`; `stageOpen` bumps `S.gen`.
- Steps: tap a row, tap the bot 100-900 ms later (while it travels to the pop slot). Flag stays set (5/5 delays; 2500 ms: fine). Bot z-index stays 20 under the stage (z 30): during the whole stage it is a blurred blob behind the text (`shots/behind-stuck-300.png`, normal: `behind-stuck-2500.png`); back in the pop it stays under the pop layer (z 21), behind sentence and menu, until the pop closes. Frames occluded in that run: 88/159.
- By design but long: bot is hit-test-occluded by the pop layer for 1.2-1.7 s of every pop open (first frame to slot arrival), and for several frames it is under the sentence/menu parts.

### C. Mood overwritten after every travel , MEDIUM
`botTo` ends with `botSet(I.botState)`, and `I.botState` is the legacy-mapped name (`attend`, `wait` -> `idle`). Measured: pop open 60 s: `attend` 13 frames, `idle` 1428; stage wait 60 s: `wait` 17 frames, `idle` 1476. attend/wait last about 0.3 s, then rest.

### D. Eyes , the answer to "waits with eyes closed"
Measured in this snapshot: eye openness (`--b-open`) is 1.0 except blinks (min .08, 67-100 ms at normal load; 133-233 ms at 4-8x CPU throttle) and mood `sleep` (.05). In 11 state runs (home 75 s, pop 60 s, stage wait 60 s, after pop/stage close 30 s, 24 hide/show cycles, 60 random rapid mood/gesture sequences, reduced 35 s) no closed or half-closed period over 300 ms outside `sleep`; leaving sleep reopens the eyes in <=83 ms. (The coordinator's note that think .6 / offline .4 hold the eye part closed does not show in this snapshot: `ch.open` eases to the design's value except in sleep, so I could not reproduce a part-closed hold.) Which sequences leave the bot in the closed mood:
1. 60 s without a pointerdown on the home: sleep at 58-63 s (by design, `sleepI`, 5 s tick).
2. Sleep fires while the user is active but sends no pointerdown: wheel/trackpad scrolling every 5 s still slept at 58 s; closing a pop with Escape after >60 s in it: asleep within ~2 s (eyes closed 7.5 s); a voice-only dictation (open tap, 60 s, no touch, tour): home reached at 79.7 s, asleep at 88 s. Cause: `I.lastTouch` is set only on pointerdown.
3. Not reproduced: any path where the eyes stay closed in pop, stage or after travel.
Also seen: after a pop-to-stage tap during the pop's travel, eyes sat at .31-.43 for 517 ms in the stage, but frames were 150-300 ms apart (long tasks of 80-390 ms during stage open from a pop): a blink stretched by dropped frames, not a mood.

### E. Frame hitches at pop and stage open, MEDIUM (stutter)
Long tasks of 80-200 ms on pop open and on stage-from-pop (up to 392 ms for a work pop to stage; 8 tasks over 80 ms in a row in most stage-from-pop runs). A frame at the first moment of a pop travel often shows the bot 20-60 px ahead, then one frame with v = 0, then moving again (kick then zero then kick, e.g. t467 d20, t500 d0, t550 d25). Closing a pop mid-open leaves the bot at the turnaround with about 80-130 ms of near-zero speed (spring reversal, expected but visible). A pure stage open/close with no interruption: no kicks above sampler noise, max step 72 px (about 2.2 px/ms peak).

### F. Pop scrim opacity jump on reverse, LOW
Close during open or reopen during close: scrim 0.127 -> 0.54 or 0 -> 0.41 in one frame (3 runs; may be partly a dropped frame, long task nearby).

### G. Bot over stage text while travelling, LOW
Stage listen -> wait travel passes over the exchange rows (overlap 0.7-1.0 of the bot's area on `.o-ex`, `.o-heard-row`, for 6-9 frames) and over the wait text when leaving. Bot is above (z 40). Packed-load frame times reach 250-460 ms in some stage runs.

## What passed
- Stage open/close uninterrupted, light/full, scrolled 0/400/500: no background cut, canvas stays 293x585 (no width/height assignments), home filter none, veil blur constant 9.6px, no leftover state (ghosts 0, lifted 0, stage hidden, bot at rest 318,700 every time).
- Pop bubble at settled state, 36 cases per width at 360/390/430 (rows at y 110/300/520/700, strip card, piece in group, share, work): bot sits on its slot beside the sentence, gap 2 px, no overlap with sentence, menu or card, nothing clipped at 360, menu bottom max 720/780. Minor: pop scrolls 8 px in 9-11 cases per width at lower rows (spec: never scrolls).
- No console errors in any run (only the GL driver notice).
- Pop close after reopen (piece): bot returns to rest, pop hidden; an apparent leftover in my harness was a pop legitimately open.
- Not reproduced: bot ending off target, clipped by a container, or left away from rest after a pop or stage closes.
