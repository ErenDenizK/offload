# Parity — step 3a (header, rows; TEMP sample, no light yet)

Contact sheet: `parity_step3a.jpg` (top: native Gallery, bottom: golden). Captured on iPhone 18 Pro / iOS 27.2, crop 0,0,1170,2340, `design/compare.py` unchanged.


Tolerances: docs/native_parity.md. ΔE = CIEDE2000; offsets in pt (candidate → golden).

| state | pass | global offset | frame mean / p95 ΔE | worst region (p95 ΔE, offset) |
|---|---|---|---|---|
| home.light | no | [11, 0] | 16.9 / 38.31 | over (71.86, [-1.0, -0.5]) |
| row.done | no | [1, 0] | 11.92 / 33.61 | burs (25.04, [0.0, 0.0]) |
| row.dropped | no | [0, 0] | 12.44 / 34.45 | staj (17.32, [0.5, -0.5]) |
| row.open | no | [1, -1] | 10.75 / 30.86 | burs (15.23, [0.0, 0.0]) |
| row.waiting | no | [2, 0] | 11.89 / 26.43 | staj (27.94, [-1.5, -0.5]) |

## Per region

| state | region | mean ΔE | p95 ΔE | over share | offset pt |
|---|---|---|---|---|---|
| home.light | dl:box | 17.99 | 64.81 | 0.7343 | [-3.0, -3.0] |
| home.light | frame | 16.9 | 38.31 | 0.7395 | [0.0, 0.0] |
| home.light | over | 21.97 | 71.86 | 0.9512 | [-1.0, -0.5] |
| home.light | pin:donem | 7.04 | 38.93 | 0.1119 | [-3.0, -3.0] |
| home.light | shape | 14.03 | 39.84 | 0.9984 | [-3.0, -3.0] |
| home.light | share:donem | 6.58 | 55.21 | 0.1031 | [-3.0, -3.0] |
| row.done | burs | 16.19 | 25.04 | 0.9729 | [0.0, 0.0] |
| row.done | frame | 11.92 | 33.61 | 0.5366 | [0.0, 0.0] |
| row.dropped | frame | 12.44 | 34.45 | 0.5689 | [0.0, 0.0] |
| row.dropped | staj | 13.45 | 17.32 | 0.9698 | [0.5, -0.5] |
| row.open | burs | 2.8 | 15.23 | 0.0797 | [0.0, 0.0] |
| row.open | frame | 10.75 | 30.86 | 0.4651 | [0.0, 0.0] |
| row.waiting | frame | 11.89 | 26.43 | 0.5331 | [0.0, 0.0] |
| row.waiting | pasaport | 13.25 | 17.38 | 0.9565 | [0.0, -0.5] |
| row.waiting | staj | 18.09 | 27.94 | 0.984 | [-1.5, -0.5] |

## Reading
- Layout: every row region sits within 0.5 pt of the golden (staj in row.waiting: 1.5 pt in x, from the background
  behind its hairline plate, see below). Header y matches (date at 273).
- Colour: the one opaque row (burs, passed) is at mean 2.8, p95 15.2: the p95 is text (SF Pro Rounded vs Inter
  glyph edges, accepted by parity §7) and the leaf's edge.
- Everything see-through fails on colour because the light and surface (step 4) are not built: the Gallery draws
  `kilDeep` flat where the golden has the room gradient. This covers the quiet rows (no ground), the done/dropped
  wells (ground alpha .17), the header region and the frame. Re-run after step 4.
- home.light here is the header only; its other regions (day line, strip, work + share) wait for the fixtures.
