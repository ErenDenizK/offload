# Parity — review fixes + step 5 (springs on the home)

Contact sheets: `parity_step5.jpg` (top native, bottom golden: home.light, home.full, row.waiting, row.done, strip.pos2, strip.end) and `devices_step5.jpg` (the app's home, no goldens: iPhone 17e 390 pt, iPhone 18 Pro 402 pt, iPhone 18 Pro Max 440 pt; light and full day each).

Frame mapping: the Gallery centres its 390 × 780 pt canvas horizontally at the screen top; the crop is written by capture_sim.sh to `crop.txt` (iPhone 18 Pro: 18,0,1170,2340 px at ×3). Centring changed no number: the frame was already cropped exactly; the black strip Eren saw was outside the crop.

## Still states (compare.py), after the independent review's fixes


Tolerances: docs/native_parity.md. ΔE = CIEDE2000; offsets in pt (candidate → golden).

| state | pass | global offset | frame mean / p95 ΔE | worst region (p95 ΔE, offset) |
|---|---|---|---|---|
| home.closedDay | no | [3, -2] | 7.33 / 30.89 | over (66.19, [1.0, 3.0]) |
| home.full | no | [3, -2] | 4.93 / 18.65 | over (67.52, [2.5, -2.0]) |
| home.full.mid | no | [2, -9] | 6.14 / 40.74 | pin:donem (60.18, [-2.0, 3.0]) |
| home.light | no | [3, -2] | 3.6 / 15.0 | over (66.79, [3.0, 1.0]) |
| home.light.scrolled | no | [0, -1] | 4.81 / 18.49 | burs (55.39, [-1.5, -1.5]) |
| row.done | no | [0, 4] | 5.84 / 26.41 | burs (8.59, [1.0, 0.5]) |
| row.dropped | no | [6, 12] | 8.21 / 42.7 | staj (31.27, [-2.5, 2.5]) |
| row.open | no | [0, 4] | 5.26 / 25.55 | burs (10.6, [1.0, 0.5]) |
| row.waiting | no | [0, 4] | 4.85 / 18.41 | pasaport (46.11, [2.5, 3.0]) |
| share.closed | no | [3, -2] | 6.0 / 23.6 | pin:donem (30.69, [-2.0, 1.5]) |
| strip.end | no | [3, -2] | 5.69 / 22.91 | dl:bar (32.16, [-3.0, 1.5]) |
| strip.many | no | [3, -2] | 6.04 / 24.03 | dl:bar (56.33, [-2.0, 1.5]) |
| strip.none | no | [3, -2] | 4.51 / 15.94 | dl (21.48, [-1.5, 2.0]) |
| strip.one | no | [3, -2] | 4.85 / 17.99 | dl:box (44.67, [-3.0, 2.0]) |
| strip.pos1 | no | [3, -2] | 6.06 / 25.05 | dl:box (46.37, [-3.0, 2.0]) |
| strip.pos2 | no | [3, -2] | 5.91 / 23.99 | dl:box (33.92, [-2.5, 2.0]) |

## Motion (ios/scripts/compare_motion.py against design/reference/motion/)

```
[data-k="dl:fizik"]          x  span  162.00  worst  12.73 pt ( 7.9 %)  settle native 29 / ref 32 frames  onset latency  36 ms  FAIL
[data-k="dl:calc"]           x  span  162.00  worst  12.79 pt ( 7.9 %)  settle native 29 / ref 32 frames  onset latency  36 ms  FAIL
[data-k="dl:quiz"]           x  span  162.00  worst  13.01 pt ( 8.0 %)  settle native 30 / ref 32 frames  onset latency  36 ms  FAIL
[data-k="burs"]              h  span   18.28  worst   0.66 pt ( 3.6 %)  settle native 17 / ref 17 frames  onset latency  47 ms  pass
```

## Reading
- Independent review (a fresh Sonnet agent shown only the sheet and spec §5.1–5.7) found: strip cards 12 pt right
  of the track, no third card peeking, the strip plate 4 pt short, the plates behind a closed group missing. Causes
  and fixes: the cards are laid out across the whole box and clipped at it (the track at the box inset); the
  strip view's bottom padding (Surfaces.stripView, 4) was missing; `Plate` clipped every outer shadow at its own
  frame (Canvas bounds), which also cut the rows' lift shadows: the Canvas now extends by the shadows' reach.
- home.light: frame mean 3.6 / p95 15.0 (6.2 / 29.3 before the review-1 fixes, 4.85 / 18.7 before this review). The opaque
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
