# Parity — review fixes + step 5 (springs on the home)

Contact sheets: `parity_step5.jpg` (top native, bottom golden: home.light, home.full, row.waiting, row.done, strip.pos2, strip.end) and `devices_step5.jpg` (the app's home, no goldens: iPhone 17e 390 pt, iPhone 18 Pro 402 pt, iPhone 18 Pro Max 440 pt; light and full day each).

Frame mapping: the Gallery centres its 390 × 780 pt canvas horizontally at the screen top; the crop is written by capture_sim.sh to `crop.txt` (iPhone 18 Pro: 18,0,1170,2340 px at ×3). Centring changed no number: the frame was already cropped exactly; the black strip Eren saw was outside the crop.

## Still states (compare.py)


Tolerances: docs/native_parity.md. ΔE = CIEDE2000; offsets in pt (candidate → golden).

| state | pass | global offset | frame mean / p95 ΔE | worst region (p95 ΔE, offset) |
|---|---|---|---|---|
| home.closedDay | no | [3, -2] | 7.74 / 31.77 | over (66.19, [1.0, 3.0]) |
| home.full | no | [3, -2] | 5.42 / 21.44 | over (67.52, [2.5, -2.0]) |
| home.full.mid | no | [2, -6] | 6.28 / 41.31 | pin:donem (61.75, [1.0, 1.5]) |
| home.light | no | [3, -2] | 4.85 / 18.65 | over (66.8, [3.0, 1.0]) |
| home.light.scrolled | no | [0, 3] | 5.41 / 26.82 | burs (52.08, [0.5, 3.0]) |
| row.done | no | [1, 7] | 5.85 / 26.36 | burs (7.81, [0.0, 0.0]) |
| row.dropped | no | [6, 13] | 8.08 / 41.78 | staj (31.53, [3.0, 3.0]) |
| row.open | no | [1, 7] | 5.37 / 27.25 | burs (10.39, [0.0, 0.5]) |
| row.waiting | no | [1, 7] | 4.9 / 19.48 | pasaport (47.86, [1.0, 2.0]) |
| share.closed | no | [3, -2] | 6.5 / 25.19 | pin:donem (30.76, [-0.5, 0.0]) |
| strip.end | no | [3, -2] | 6.02 / 24.22 | dl:bar (34.67, [2.5, -0.5]) |
| strip.many | no | [3, -2] | 6.58 / 26.22 | dl:bar (56.62, [-2.5, 2.5]) |
| strip.none | no | [3, -2] | 4.87 / 17.81 | dl (30.75, [0.0, 2.0]) |
| strip.one | no | [3, -2] | 5.38 / 20.37 | dl:box (50.15, [2.0, 1.5]) |
| strip.pos1 | no | [3, -2] | 6.57 / 26.92 | dl:bar (56.05, [-3.0, 0.5]) |
| strip.pos2 | no | [3, -2] | 6.44 / 26.16 | dl:box (49.43, [0.5, 2.0]) |

## Motion (ios/scripts/compare_motion.py against design/reference/motion/)

```
[data-k="dl:fizik"]          x  span  162.00  worst  12.73 pt ( 7.9 %)  settle native 29 / ref 32 frames  onset latency  36 ms  FAIL
[data-k="dl:calc"]           x  span  162.00  worst  12.79 pt ( 7.9 %)  settle native 29 / ref 32 frames  onset latency  36 ms  FAIL
[data-k="dl:quiz"]           x  span  162.00  worst  13.01 pt ( 8.0 %)  settle native 30 / ref 32 frames  onset latency  36 ms  FAIL
[data-k="burs"]              h  span   18.28  worst   0.66 pt ( 3.6 %)  settle native 17 / ref 17 frames  onset latency  47 ms  pass
```

## Reading
- home.light: frame mean 4.85 / p95 18.7 (was 6.2 / 29.3 before the fixes: fade, bot, strip bleed). The opaque
  row (row.open burs) is at 2.5 / 10.4 with 0 offset; row.done burs 3.8 / 7.8, 0 offset.
- Global offset [3, −2] on states with the lit header in view: unchanged by centring the frame, and absent from the
  text-only regions (day line `shape` [0.5, 0]). It is the light's caustics at another time; re-check with the
  goldens' light time.
- Row settle (Burs formu → done, `settle`): the shape passes (worst 0.66 pt of 18.3, settle 17 / 17 frames).
  Onset latency 47 ms: the first animated frame comes about three frames after the trigger (state change →
  render), measured on the simulator; to measure on the device.
- Strip slide (`stack`, 0 → 1): settle 29 vs 32 frames, worst 12.7 pt (7.9 %) after onset alignment, onset
  36 ms. The native curve follows the documented spring (spec §7: k 223.8, c 28.7; an offline integration of it
  matches native within a few pt). The prototype's recorded curve is slower than that spring early on (frame 2: 13.0
  vs 11.0; frame 6: −41.0 vs −48.1), so either the prototype drives the strip with something besides the
  documented stack spring, or the record is late. Question for the lead.
- Not done in step 5: the strip's channel is stepped by a Task loop (8 ms sleeps); a display-link driver would
  cut the onset latency. Row FLIP of the rows below (they move with SwiftUI's layout animation, not probed).
