# QA2: motion sweep of `.qa2/snapshot.html`

Scope: the frozen snapshot only (skin Kil). 473 trials run; each samples every tracked element's rect each rAF frame
(flow-relative for the home, phone-relative for pop/stage/bot), text-node boxes for overlap, ancestor-clipped overflow,
console errors, and a half-state check 1.5 s after the last tap (running animations, inline leftovers, and a geometry
comparison against a forced re-render). Scripts and raw data are in `.qa2/` (`runner.js`, `sampler.js`, `matrix.js`,
`results2/*.jsonl`, `summ2.txt`). Screenshots are in `.qa2/shots/`.

Matrix actually run: motions day, work, group (Ev), pop, overview, stage, each opening and closing, second tap at 25 / 50 / 75 %
of the measured duration, and 5 taps in 400 ms (`base`, widths 360, 390, 430, packed day: 145 trials); light day (390: 48);
reduced motion (390: 48); deadlines 0 / 1 / 8 (390: 120; set through a probe copy `snapshot_probe.html` that only adds `_S`/`_render`
seams); groups of 2 / 4 / 9 / 12 (390 full set, 360 and 430 at 50 % and rapid: 96); wheel scroll during every motion and strip drag
during a group opening (390 and 360/430 again, 3 variants each); stage again with a fixed 900 ms duration (24).

Measurement rules: a "jump" is more than 40 px in one frame after normalising to a 16.7 ms frame, more than 2.5 times the
neighbouring frames, and the frame itself at most 21 ms long (slower frames are the software-GL stall and are not reported).
Taps are synthetic pointer events hit-tested at the element's current centre.

## Findings

| # | Severity | Finding | Steps | Measured | Screenshot |
|---|----------|---------|-------|----------|-----------|
| 1 | major | Uncaught `TypeError: Cannot read properties of undefined (reading 'forEach')` in the spring tick (`FX.tick`, snapshot.html line 978, `m.cues.forEach`) when a group in its square form (9 or more things) is reversed mid-motion. Twice (of 96 group trials) the group was left in a half state. | 390 wide, full day. `oli._add('Ev', [7 titles])` (9 things) or 10 titles (12 things). Tap `Ev`, tap it again at about 50-75 % of the motion (g12 open: ~750 ms; g9 close: ~820 ms). | 25 of 36 reruns of g9/g12 throw the error (g9: 360, 390; g12: 390; none for 2 and 4 things). Half state seen twice in the matrix: `.o-stack-body` left with inline `height:1.48px; overflow:hidden` (g12 open @50 %, taps at 11 and 808 ms, ended open) and `height:448.91px; overflow:hidden` (g9 close @75 %); `today` was 7 to 9 px off the re-rendered layout (910.7 vs 917.8; 463.3 vs 470.8). Not reproduced in 66 further reruns, so no screenshot of the half state. The page keeps animating after the error (day line still springs). | `.qa2/shots/after-forEach-error.png` (error trial, settled) |
| 2 | major | Opening a work (tap the backing): the rows below lag the growing card, so their text is drawn on top of each other for 45-165 ms, and the week-graph box snaps open in one frame. Closing starts with the mirror snap. | Any width, light or full. Tap `.o-work-back` of "Dönem projesi". | First frame (about 48 ms): card 132 to 149 px (+17) while the next row does not move (537 to 537); lag 12 px at 85 ms, 6 px at 169 ms. `pin:donem#days` height 6 to 56 (+50 px) and `#prior` y +54 px in one frame (16 ms), then the reverse at the interrupting tap. Text overlap "Literatür özeti" with "Okul" is 85 % of the box area for 45-157 ms; seen in 40 of 60 work trials (all widths) and in the light day ("Staj maili" with "İş", 85 %). At 430 "Sonuç bölümünü yaz" with the detail line overlaps 55 % for up to 490 ms. | `.qa2/shots/work-slow-strip.png` (time-dilated 0.06x: +0, 8, 25, 60, 120 ms; rows show doubled text) |
| 3 | major | A tap on the visible ✕ of a pop or the overview is swallowed for the first 270-300 ms: the ✕ is drawn at opacity 0.4 to 0.97 but hit-testing returns `.o-pop-kind`. A tap that reverses an opening is dropped (rule 5). | Tap a deadline card ("Burs formu") or "Teslimler"; tap the ✕ position at 100-250 ms. | Hit-test at the ✕ centre: pop opening returns `o-pop-kind` until 303 ms (✕ opacity reaches 0.92 at 217 ms); overview until 268 ms. the interrupting tap at 25 % was dropped (pop stayed open) in 4 pop trials and 4 overview trials, and at 50 % in 3 more overview trials, at all three widths. | `.qa2/shots/pop-x-early.png` (166 ms after the tap, ✕ visible) |
| 4 | minor | Rapid reversal of an opening/closing group: pieces cross and their text overlaps, and new squares jump. | Group of 4 (`_add('Ev',[2])`) at 360: open, then 5 taps in 400 ms. Also g9 and g12 at 360/390. | Text overlap "Duş" with "Ek şey 1" 92 % for 326-559 ms (g4 close, rapid); g9 "Ek şey 4" with "Ek şey 6" 91-96 % for 100-300 ms; g12 squares `x24_4`..`x28_8` jump 45-97 px in one frame at 264-390 ms (3 trials). | `.qa2/shots/g4-rapid-strip.png` (time-dilated 250, 330, 400, 470 ms) |
| 5 | minor | Reduced motion: after rapid taps on a pop, the strip card "Burs formu" stayed 152x100 px against 147.3x96.9 px after a re-render (a leftover press scale, 5 px). | `prefers-reduced-motion: reduce`, packed day, open then close a deadline pop with 5 taps in 400 ms. | 1 of 48 reduced trials. | none (not reproduced) |

Notes on what is not a finding (so nobody chases it): `null.d` TypeError in overview-rapid with 1 deadline came from my probe
removing `due` from the tapped thing (harness artefact, dropped). Group of 2 at 430 showing a dropped second tap was a bad
duration estimate, not reproducible (6 reruns clean). Day-line one-frame steps of 50 to 98 px in 11 of 62 trials sit on frames
of 16 to 25 ms with neighbours at 11 to 20 px: peak spring velocity plus a slow frame, no snap or disappearance found.
Reduced motion jumps positions by design (day 151 px, bot 300 px) and cross-fades.

## Passed

- Day line (62 trials, 360/390/430, light and full, 0/1/8 deadlines, reduced): every open/close/morph interrupted at 25 / 50 / 75 % and with 5 taps in 400 ms ended in the state the tap parity predicts (0 mismatches), no element vanished and returned, no text overlap, no residue after 1.5 s (0 drift, 0 running animations), no console error.
- Group (2 and 4 things, and 9/12 for single taps and uninterrupted): consistent end state, no overflow, no leftovers.
- Stage (36 trials, all three widths, 25 / 50 / 75 % and rapid, both directions): 0 state mismatches, 0 text overlap, 0 half states, 0 errors. Element hide/show patterns are the stage mounting.
- Strip drag during a group opening (390 and 430, 3 variants each; 360 after scrolling both into view): strip followed the finger (-24 px steps), snapped on card boundaries (-162 or -324 px), group finished open, no jumps, no overlap, no errors. Wheel scroll during all 12 motions: home scrolled (0 to 400 px), no jumps (rows measured flow-relative), no new errors.
- Layout: no element outside the phone horizontally (0 in 473 trials, widths 360/390/430), no horizontal page scroll (document, home and flow all 0).
- Half state after 1.5 s: 0 running finite animations in any trial; no inline leftovers outside finding 1 and 5; the work card, day line, overview and pop settle to the re-rendered geometry (0 px drift in 465 of 473 trials).
- Deadlines 0 and 1: the quiet line / single card render and open/close without errors (pop and overview rows skipped where the touched thing or label does not exist).
- Console: no error or warning other than finding 1 and the harness artefact above.

## Limits

Software GL gives frames of 60-650 ms in many trials (not reported). Durations were calibrated from element activity, so
"50 %" is approximate (actual tap times are in `results2/*.jsonl`, field `taps[].real`); stage uses a fixed 900 ms. Time-dilated
screenshots scale `performance.now` and rAF stamps only (springs slow down, CSS timers do not). A stale `results/` folder
from a first run with an older sampler is left in `.qa2/` (I was not allowed to delete it); `results2/` is the real data.
