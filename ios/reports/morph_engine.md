# Morph engine: measured (2026-11-30, iPhone 18 Pro simulator, 2 runs per case)

Reproduce: `ios/scripts/motion_run.sh -n 2 pop.open pop.close popdl.open popdl.close overview.open overview.close`,
`ios/scripts/motion_run.sh -n 2 -a "-slowMotion 4" work.open work.close group.open group.close dayline.open dayline.close`,
then `python3 ios/scripts/morph_table.py`.

- Driver-driven morphs (pops, overview) run on fixed 60 Hz steps in motion runs: samples land exactly on the
  recordings' frame times. SwiftUI-animated morphs (work, group, day line) run 4× slowed and are rescaled, which
  divides the simulator's frame-timing jitter by 4.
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
