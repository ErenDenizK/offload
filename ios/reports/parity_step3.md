# Parity — step 3 (home from fixtures through the core; no light yet)

Contact sheet `parity_step3.jpg` (top native, bottom golden): home.light, row.waiting, home.full, strip.pos2, strip.none, row.done.

## compare.py (unchanged)


Tolerances: docs/native_parity.md. ΔE = CIEDE2000; offsets in pt (candidate → golden).

| state | pass | global offset | frame mean / p95 ΔE | worst region (p95 ΔE, offset) |
|---|---|---|---|---|
| dayline.open | no | [11, 0] | 19.4 / 51.03 | shape (69.63, [-2.0, 3.0]) |
| home.closedDay | no | [3, 1] | 14.94 / 41.66 | over (71.45, [3.0, -1.5]) |
| home.full | no | [3, 1] | 15.98 / 41.14 | over (75.89, [2.0, 1.0]) |
| home.full.end | no | [1, -9] | 10.02 / 47.41 | past (18.79, [-3.0, -3.0]) |
| home.full.mid | no | [0, 11] | 10.05 / 51.92 | burs (73.33, [0.0, 2.0]) |
| home.light | no | [3, 1] | 15.78 / 40.74 | over (73.39, [3.0, -1.0]) |
| home.light.end | no | [21, -17] | 11.3 / 43.33 | past (34.01, [-1.0, -2.0]) |
| home.light.scrolled | no | [0, 15] | 11.92 / 51.72 | burs (76.12, [-2.5, -1.0]) |
| row.done | no | [-12, 19] | 10.86 / 45.82 | burs (27.69, [1.5, -3.0]) |
| row.dropped | no | [-7, -23] | 11.53 / 47.3 | staj (17.53, [1.5, -1.5]) |
| row.open | no | [10, -13] | 11.51 / 51.89 | burs (78.07, [-1.5, 1.5]) |
| row.waiting | no | [21, -17] | 11.3 / 43.32 | pasaport (40.95, [0.0, 0.5]) |
| share.closed | no | [3, 1] | 16.13 / 40.17 | pin:donem (73.16, [-0.5, -0.5]) |
| strip.end | no | [3, 1] | 15.83 / 40.51 | dl:bar (36.11, [-3.0, -0.5]) |
| strip.many | no | [3, 1] | 16.17 / 41.23 | dl:bar (57.11, [-3.0, -1.5]) |
| strip.none | no | [3, 1] | 15.03 / 38.29 | dl (21.89, [-1.5, 1.5]) |
| strip.one | no | [3, 1] | 15.9 / 40.9 | dl:box (44.19, [-3.0, 1.0]) |
| strip.pos1 | no | [3, 1] | 16.24 / 41.96 | dl:bar (56.05, [-3.0, 1.5]) |
| strip.pos2 | no | [3, 1] | 16.1 / 41.26 | dl:bar (52.8, [-3.0, 1.5]) |

## Region offsets with the global shift pinned to 0 (pt; ±6 = search limit, i.e. no lock)

| state | region | dx | dy |
|---|---|---|---|
| home.light | over | -2.5 | -0.5 |
| home.light | shape | 3.5 | 1.0 |
| home.light | dl:box | 2.0 | 2.0 |
| home.light | pin:donem | 5.5 | -4.0 |
| home.light | share:donem | -1.0 | -3.5 |
| home.full | over | 5.0 | -4.0 |
| home.full | shape | 3.5 | 1.0 |
| home.full | dl:box | 0.0 | 2.0 |
| home.full.mid | pin:donem | 4.5 | 5.5 |
| home.full.mid | burs | -2.5 | -1.0 |
| home.full.mid | stack:g:Ev | -1.0 | -5.5 |
| home.light.scrolled | burs | 6.0 | 0.0 |
| home.light.scrolled | stack:g:Ev | -5.5 | -4.5 |
| home.light.scrolled | staj | 0.5 | 6.0 |
| home.closedDay | over | -3.5 | 0.0 |
| home.closedDay | pin:donem | -6.0 | -1.5 |
| row.open | burs | 6.0 | 0.0 |
| row.done | burs | -1.5 | -6.0 |
| row.waiting | staj | 0.5 | 6.0 |
| row.waiting | pasaport | -0.5 | 3.5 |
| row.dropped | staj | -4.0 | 6.0 |
| share.closed | pin:donem | -1.5 | 6.0 |
| strip.end | dl:box | 1.5 | 2.5 |
| strip.end | dl:bar | -2.0 | -0.5 |
| strip.many | dl:box | 0.0 | 2.0 |
| strip.many | dl:bar | 4.0 | -3.5 |
| strip.none | dl | 1.5 | 2.5 |
| strip.one | dl:box | 0.0 | 2.0 |
| strip.pos1 | dl:box | 0.0 | 2.5 |
| strip.pos1 | dl:bar | 0.0 | 2.5 |
| strip.pos2 | dl:box | 0.5 | 2.5 |
| strip.pos2 | dl:bar | -2.0 | -0.5 |

## Reading
- compare.py's global offset locks onto the background (golden: lit room; native: flat `kilDeep`), so its
  region offsets are not a layout measure yet; neither are the pinned-zero offsets, many of which sit at the
  search limit. Layout is judged here by eye on the contact sheet: header, day line, strip label, box, cards,
  bar window and dots, the pinned work, rows, groups, picks, Bekleyenler, Önümüzde/Yarın land at the golden's
  positions within a few pt in every state looked at. Re-measure after step 4, when both have the same ground.
- Known text differences: glyphs (SF Pro Rounded vs Inter) wrap "Calculus ödev seti" differently.
- Not built yet: "Dün dört şey kapandı" (history line, number in words), the day line's open form (dayline.open
  shows closed), group / work open forms (step 7), the past (home.*.end).
