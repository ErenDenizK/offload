# Morph engine: measured (2026-11-30, iPhone 18 Pro simulator, 2 runs per case)

Reproduce: `ios/scripts/motion_run.sh -n 2 pop.open pop.close popdl.open popdl.close overview.open overview.close`,
`ios/scripts/motion_run.sh -n 2 -a "-slowMotion 4" work.open work.close group.open group.close dayline.open dayline.close`,
then `python3 ios/scripts/morph_table.py`.

- Driver-driven morphs (pops, overview) run on fixed 60 Hz steps in motion runs: samples land exactly on the
  recordings' frame times. SwiftUI-animated morphs (work, group, day line) run 4× slowed and are rescaled, which
  divides the simulator's frame-timing jitter by 4.
- Ruling (lead, 2026-11-30): for group and day line the token `stack` spring is the truth, not the recordings. The
  recordings' 3–4 pt lag against their own spring is a capture artefact (browser frame timing). Group and day line
  are judged on the "vs stack rule" rows and pass; their "FAIL" rows against the recordings (and those of the fixed
  entries, which are day-line pieces) do not count.
- Group compares with both ends normalised (`--norm`): the native title is 56 pt, the recording's 50.
- "vs stack rule" rows compare against the token spring itself from the native start to the native end
  (synth_motion.py). The recordings of group and day line deviate 3.0–4.2 pt from their own token spring (browser
  frame timing); native follows the spring within 0.5–1.7 pt, so the remaining 3–4.6 pt against the recordings is
  the recordings' lag, not the native curve.
- Work day plates: the recording's #d0/#d1 jump 17–31 pt in their first frame (a FLIP glitch in the prototype), so
  they are judged against the stack rule. Group open: the recording lays the first-row pieces out full width and
  snaps them to half width at the end (prototype glitch); those two are judged on close only.
- A few "FAIL" verdicts at ≤ 3 pt come from settle: the row below the work settles 3 frames before the recording.

| case | direction | run | max rect error (pt) | max radius error (pt) | settle native/ref (frames) | pass |
|---|---|---|---|---|---|---|
| 1 row → pop | open | 1 | 0.28 | 0.00 | 12/12 | pass |
| 1 row → pop | open | 2 | 0.28 | 0.00 | 12/12 | pass |
| 1 row → pop | close | 1 | 0.27 | 0.00 | 13/12 | pass |
| 1 row → pop | close | 2 | 0.27 | 0.00 | 12/12 | pass |
| 2 strip card → pop | open | 1 | 0.01 | 0.00 | 27/27 | pass |
| 2 strip card → pop | open | 2 | 0.01 | 0.00 | 27/27 | pass |
| 2 strip card → pop | close | 1 | 0.52 | 0.01 | 27/27 | pass |
| 2 strip card → pop | close | 2 | 0.52 | 0.01 | 27/27 | pass |
| 3 work | open | 1 | 1.35 | 0.25 | 25/26 | FAIL |
| 3 work | open | 2 | 1.64 | 0.24 | 25/26 | pass |
| 3 work | close | 1 | 1.84 | 0.32 | 25/26 | pass |
| 3 work | close | 2 | 1.68 | 0.28 | 25/26 | FAIL |
| 3 work, day plates | open | 1 | 0.12 | 0.01 | 22/22 | pass |
| 3 work, day plates | open | 2 | 0.19 | 0.01 | 22/22 | pass |
| 3 work, day plates | close | 1 | 0.13 | 0.01 | 22/22 | pass |
| 3 work, day plates | close | 2 | 0.11 | 0.01 | 22/22 | pass |
| 4 group | open | 1 | 4.62 | 0.00 | 28/31 | FAIL |
| 4 group | open | 2 | 3.96 | 0.00 | 28/31 | FAIL |
| 4 group | close | 1 | 3.46 | 0.00 | 29/31 | FAIL |
| 4 group | close | 2 | 4.11 | 0.00 | 28/31 | FAIL |
| 4 group, vs stack rule | open | 1 | 1.54 | 0.00 | 27/29 | pass |
| 4 group, vs stack rule | open | 2 | 0.65 | 0.00 | 28/29 | pass |
| 4 group, vs stack rule | close | 1 | 1.38 | 0.00 | 27/29 | pass |
| 4 group, vs stack rule | close | 2 | 1.37 | 0.00 | 28/29 | pass |
| 5 day line | open | 1 | 2.94 | 0.00 | 29/31 | pass |
| 5 day line | open | 2 | 3.01 | 0.00 | 29/31 | FAIL |
| 5 day line | close | 1 | 4.23 | 0.00 | 29/31 | FAIL |
| 5 day line | close | 2 | 3.15 | 0.00 | 29/31 | FAIL |
| 5 day line, vs stack rule | open | 1 | 1.20 | 0.00 | 28/29 | pass |
| 5 day line, vs stack rule | open | 2 | 1.25 | 0.00 | 28/29 | pass |
| 5 day line, vs stack rule | close | 1 | 1.72 | 0.00 | 28/29 | pass |
| 5 day line, vs stack rule | close | 2 | 1.73 | 0.00 | 28/29 | pass |
| 6 overview | open | 1 | 0.01 | 0.00 | 30/30 | pass |
| 6 overview | open | 2 | 0.01 | 0.00 | 30/30 | pass |
| 6 overview | close | 1 | 0.62 | 0.00 | 28/30 | pass |
| 6 overview | close | 2 | 0.62 | 0.00 | 28/30 | pass |
| 7 fixed entries (day line) | open | 1 | 3.00 | 0.00 | 29/30 | FAIL |
| 7 fixed entries (day line) | open | 2 | 3.00 | 0.00 | 29/30 | FAIL |
| 7 fixed entries (day line) | close | 1 | 4.12 | 0.00 | 29/31 | FAIL |
| 7 fixed entries (day line) | close | 2 | 3.64 | 0.00 | 29/31 | FAIL |

clock: motion clock (fixed 60 Hz steps) for the driver-driven pops and overview; wall clock (display frame time) for SwiftUI-animated work, group, day line.

## Mid-flight reversal (stagger)

The prototype turns a staggered piece that is already moving at once, from its value and velocity; only a piece at
rest waits its stagger (core.js FX.to with `delay`, `moving(el)`; spread, placeDay). Natively the pieces ran on
SwiftUI's delayed springs, which cannot do this: a pending `.delay` animation still fires after a reversal (a folded
group piece that had not started flashed to opacity 0.47 after an early flip), and an in-flight one is added to
rather than turned (it went on towards the old target for its stagger).

Now the staggered pieces (group pieces, day-line pieces) each run on their own `stack` channel in `StaggerDriver`
(Motion/Stagger.swift, one display link per set, on the wall clock so motion runs log them with the SwiftUI parts
around them): at rest a piece waits its stagger holding its value; in flight or still waiting it turns at once, keeping
its velocity (its waiting start is dropped). A group piece's flight keeps the start scale it left rest with
(spreadScale or gatherScale), so a turn never jumps the scale. Other staggers: the menu parts' fade-in delay is an
insertion transition whose removal has no delay (a reversal removes at once); the tour's landings are sequential
steps of a task, not delays (a touch cuts the tour and lands the rest together). Neither waits on a reversal.

Reproduce: `ios/scripts/motion_run.sh -n 2 -a "-slowMotion 4" group.flip dayline.flip` (open, then close at 40 % of
the stack spring's settling time, 0.27 s; `-flipAt 0.05` flips while most pieces are still waiting), then
`python3 ios/scripts/flip_motion.py --keys '^\.o-day|data-k="(dus|masa|n1|n2|stack:g:Ev)"' ios/.shots/motion/*.flip.*.json`.
The script fits each piece's flight before the flip on the stack spring and finds the hold τ that best explains its
curve after the flip (τ = 0: it turned on the flip).

| run (slowed 4×, real time) | worst hold before turning, staggered pieces | largest step near the flip / in flight |
|---|---|---|
| before, day line (flip 271 ms) | 79 ms (4.7 frames; e0 time and name), 38 ms (e2), 78 ms (a separator's fade) | no step beyond the flight's own |
| before, group (flip 273 ms) | 50 ms (dus), 35 ms (masa), 23 ms (n1), 12 ms (n2) | no step beyond the flight's own |
| after, day line run 1 / 2 | 0 ms / 0 ms (every piece) | none beyond the flight's own (≤ 4.8 / 4.95 pt) |
| after, group run 1 / 2 | 0 ms / 0 ms (every piece) | none beyond the flight's own (≤ 7.1 / 9.8 pt) |
| after, early flip (38 ms) | moving pieces 0 ms; pieces still waiting stay put (drift ≤ 0.75 pt at opacity 0) | none beyond the flight's own |

No piece holds or jumps at the turn: the largest frame-to-frame step within three frames of the flip is never larger
than the piece's own largest step in flight. The gap between a drawn curve and the fitted at-once turn is 0.1–8 pt;
the unstaggered body height (`stack:g:Ev`, `.o-day`, SwiftUI's own spring) shows the same 2.5–5.8 pt gap, so that
is the fit's floor on this simulator, not a hold.

Unchanged morphs after the move (2 runs, slowed 4×): group vs stack rule 0.70–1.76 pt, day line vs stack rule
1.19–1.53 pt (all pass); single pieces against the stack rule: day line ≤ 2.20 pt, group ≤ 1.37 pt, settle equal or
within one frame. Against the recordings the fixed entries read 4.5–5.3 pt (before 3.0–4.1); by the ruling above that
row is the recordings' lag and does not count.

## Piece → pop and share → pop

No recording exists for either, so both are judged against the pop spring rule (synth_motion.py: one progress on
`pop` from the native source rect to the native card rect). Reproduce: `ios/scripts/motion_run.sh -n 2 poppiece.open
poppiece.close popshare.open popshare.close`, then `python3 ios/scripts/morph_table.py` (cases 8 and 9). poppiece opens
the Ev group's piece n1 (group.open.4); popshare opens the open work's share row (work.open). A pop run now waits for
its spring to rest before it writes the log: over the open group the loaded simulator drew too few frames in 1.4 s.

| case | direction | run | max rect error (pt) | max radius error (pt) | settle native/ref (frames) | pass |
|---|---|---|---|---|---|---|
| 8 group piece → pop | open | 1 | 0.01 | 0.00 | 27/27 | pass |
| 8 group piece → pop | open | 2 | 0.01 | 0.00 | 27/27 | pass |
| 8 group piece → pop | close | 1 | 0.31 | 0.01 | 27/26 | pass |
| 8 group piece → pop | close | 2 | 0.31 | 0.01 | 26/26 | pass |
| 9 share → pop | open | 1 | 0.00 | 0.00 | 22/22 | pass |
| 9 share → pop | open | 2 | 0.00 | 0.00 | 22/22 | pass |
| 9 share → pop | close | 1 | 0.01 | 0.01 | 22/22 | pass |
| 9 share → pop | close | 2 | 0.13 | 0.05 | 22/22 | pass |

Content: the share row shows the head itself (the same row; the band below it is uncovered by the growing clip), so
it travels as one element. A piece did not: the head's row content rode the piece's plate from the first frame, and the
piece itself stayed drawn under the pop. Now the piece is hidden while it is the pop's source (as a row is), its own
content (mark and name in the piece's form) fades out in the flight's first third and the head's content fades in in
its last third (Morph.fadeOut / fadeIn), on the one plate. Logged (`.o-pop-clone`, `.o-pop-card-content`, x = p):
open, the piece's content fades over p 0.04–0.33 and the head's over 0.68–1.0; close, 0.31–0.0 and 0.94–0.75; no
frame shows both. That the hidden piece is gone from the home copies is by construction (opacity 0 while it is the
pop's source), not measured.

## The overview is an ordinary pop (lead's ruling, 2026-11-30: the code beats the prose)

`SheetLayer.appear` is gone. The overview (and the past) now follow core.js `openDue` / `openPast` → `popDrive`,
`apply` (core.js:2516–2526): one plate from the source's rect (`dl:box`, the past line) to the card, frame and corners on
p; on it two skins, the card's opaque from p 0 and the source's over it at 1 − ramp(p, `plateSkinFade` .05–.7)
(`MorphPlate(skin:)`); a copy of the source's content (the strip's cards and day bar at the strip's resting position,
`StripView(cloneWidth:)`, or the past line) rides the plate at 1 − ramp(p, `cloneFade` 0–.45); the card's content at
ramp(p, `cardContentIn` .25–.75); both clipped to the plate. The past line has no ground or corners, so its skin is
empty and its corners grow from square (core.js relR on `.o-past-line`). The overview motion run now waits for the
sheet's spring to rest before it writes its log (the copy made the loaded simulator draw fewer frames in 1.4 s).

| case | direction | run | max rect error (pt) | max radius error (pt) | settle native/ref (frames) | pass |
|---|---|---|---|---|---|---|
| 6 overview | open | 1 | 0.01 | 0.00 | 30/30 | pass |
| 6 overview | open | 2 | 0.01 | 0.00 | 30/30 | pass |
| 6 overview | close | 1 | 0.39 | 0.00 | 28/30 | pass |
| 6 overview | close | 2 | 1.53 | 0.00 | 28/30 | pass |

The strip's cards never vanish at once: logged `.o-pop-clone` (x = p, opacity) on open reads 1, 1, .908, .723, .496,
.259, .031, 0 over the first seven frames (p 0 → .53); on close it is 0 until p .46 and rises to 1 at p 0, where the
sheet leaves and the home's own strip (never hidden) is under it. A slowed screenshot (`-slowMotion 12`) shows the
copy's cards and bar at the plate's top, half faded, with the card's day list fading in under them.
