# Parity — step 7 (work and groups open/close) + full set

Contact sheet `parity_step7.jpg` (top native, bottom golden): work.closed, work.open, group.open.4, group.open.9. iPhone 18 Pro, light time 0, compare.py unchanged.

## Full set (34 states)

| state | frame mean / p95 | regions (mean / p95, offset pt) |
|---|---|---|
| group.closed.2 | 5.54 / 31.23 | stack:g:Ev 4.48 / 14.64 [-1.5, -2.5] |
| group.closed.4 | 6.26 / 40.44 | stack:g:Ev 3.42 / 17.05 [-2.5, -3.0] |
| group.closed.9 | 6.26 / 40.47 | stack:g:Ev 3.45 / 17.76 [-2.5, -3.0] |
| group.open.4 | 6.75 / 46.29 | stack:g:Ev 7.78 / 59.64 [2.5, -2.5] |
| group.open.9 | 6.34 / 44.2 | stack:g:Ev 5.37 / 40.47 [-1.5, -1.0] |
| home.closedDay | 3.26 / 14.96 | over 8.54 / 64.72 [1.0, 3.0]; pin:donem 5.16 / 22.94 [-3.0, 2.5] |
| home.full | 3.42 / 15.47 | dl:box 5.35 / 46.27 [-3.0, 2.0]; over 9.32 / 66.35 [2.5, -2.0]; shape 2.86 / 8.87 [0.5, 0.0] |
| home.full.mid | 5.87 / 40.52 | burs 5.19 / 52.04 [-1.0, -1.5]; pin:donem 10.95 / 60.18 [-2.0, 3.0]; stack:g:Ev 3.4 / 16.77 [-2.5, -3.0] |
| home.light | 3.28 / 14.84 | dl:box 4.89 / 39.38 [-1.0, 2.0]; over 8.82 / 65.7 [3.0, 1.0]; pin:donem 3.26 / 14.4 [-3.0, 1.0]; shape 2.86 / 8.87 [0.5, 0.0]; share:donem 2.8 / 8.31 [-3.0, 1.5] |
| home.light.scrolled | 4.02 / 18.93 | burs 6.98 / 55.39 [-1.5, -1.5]; stack:g:Ev 2.49 / 5.34 [-0.5, 0.5]; staj 5.15 / 41.32 [-0.5, -2.0] |
| menu.less | 4.58 / 22.63 | pop.card 4.99 / 40.76 [0.0, -0.5] |
| menu.notToday | 9.23 / 71.5 | pop.card 2.82 / 15.56 [0.0, -0.5] |
| menu.pickDay | 10.24 / 73.89 | pop.card 2.82 / 15.56 [0.0, -0.5] |
| menu.whole | 12.58 / 76.43 | pop.card 7.83 / 41.95 [-1.5, -1.0] |
| pop.closedShare | 20.04 / 79.36 | pop.card 10.18 / 39.95 [0.0, -0.5] |
| pop.done | 16.24 / 84.53 | pop.card 11.62 / 18.11 [0.5, 2.5] |
| pop.share | 5.16 / 27.56 | pop.card 5.02 / 40.76 [0.0, -0.5] |
| pop.steps | 13.85 / 74.45 | pop.card 9.71 / 39.14 [1.0, -1.0] |
| pop.strip | 7.96 / 78.37 | pop.card 2.18 / 10.38 [0.5, 0.0] |
| pop.thing | 9.1 / 82.24 | pop.card 3.43 / 19.7 [0.0, -0.5] |
| pop.waiting | 8.82 / 81.1 | pop.card 2.82 / 15.56 [0.0, -0.5] |
| row.done | 6.74 / 40.05 | burs 6.97 / 26.16 [-0.5, -3.0] |
| row.dropped | 6.93 / 40.37 | staj 5.96 / 35.0 [0.0, 0.0] |
| row.open | 6.59 / 41.93 | burs 9.9 / 59.11 [0.0, -2.0] |
| row.waiting | 5.35 / 30.05 | pasaport 3.76 / 13.25 [1.0, -2.0]; staj 3.27 / 8.09 [-0.5, 0.5] |
| share.closed | 3.72 / 17.05 | pin:donem 7.15 / 30.52 [-2.0, 1.5] |
| strip.end | 3.07 / 13.22 | dl:bar 4.68 / 32.16 [-3.0, 1.5]; dl:box 3.76 / 27.17 [-1.5, 2.0] |
| strip.many | 3.42 / 14.66 | dl:bar 8.77 / 56.33 [-2.0, 1.5]; dl:box 5.26 / 36.48 [-3.0, 2.0] |
| strip.none | 3.01 / 12.44 | dl 3.36 / 21.37 [-1.5, 2.0] |
| strip.one | 3.35 / 14.37 | dl:box 5.04 / 44.67 [-3.0, 2.0] |
| strip.pos1 | 3.44 / 15.59 | dl:bar 5.26 / 33.77 [-3.0, 1.5]; dl:box 5.41 / 46.37 [-3.0, 2.0] |
| strip.pos2 | 3.3 / 15.35 | dl:bar 4.87 / 32.7 [-3.0, 1.0]; dl:box 4.76 / 33.92 [-2.5, 2.0] |
| work.closed | 4.16 / 20.1 | pin:donem 6.41 / 19.84 [0.0, 0.5] |
| work.open | 3.48 / 18.47 | pin:donem 3.54 / 26.44 [0.5, -0.5] |

## Motion

```
[data-k="pin:donem"]         h  span   56.80  worst   5.71 pt (10.1 %)  settle native 24 / ref 26 frames  onset latency  72 ms  FAIL
[data-k="pin:donem"]         h  span   56.80  worst   5.61 pt ( 9.9 %)  settle native 23 / ref 26 frames  onset latency  32 ms  FAIL
[data-k="stack:g:Ev"]        h  span  108.00  worst   5.32 pt ( 4.9 %)  settle native 29 / ref 31 frames  onset latency  31 ms  FAIL
[data-k="stack:g:Ev"]        h  span  108.00  worst   3.91 pt ( 3.6 %)  settle native 30 / ref 31 frames  onset latency  21 ms  FAIL
[data-k="dl:fizik"]          x  span  162.00  worst   6.45 pt ( 4.0 %)  settle native 30 / ref 31 frames  onset latency   3 ms  FAIL
[data-k="burs"]              h  span   18.28  worst   0.48 pt ( 2.6 %)  settle native 18 / ref 18 frames  onset latency  77 ms  pass
```

## Reading
- Work open: frame 3.5 / 18.5, work region 3.5 / 26.4 at [0.5, −0.5]; closed 4.2 / 20.1 at [0, 0.5]. Heights follow
  the content: 111.5 → 166.1 (golden 111.3 → 168.1). `Surfaces.work` / `workOpen` say 110.3 / 155.1, which disagrees
  with the goldens and the frame data (stale tokens?). The motion shape is 10 % off with settle 23–24 vs 26 frames.
- Groups: the open body grows on `stack`, within 3.6–4.9 % of the recording, settle 29–30 vs 31. Pieces follow the
  density rule (2 → rows, 4 → half rows, 9 → four squares then rows). Region 5.4–7.8 mean, offsets ≤ 3 pt.
- Independent review (Sonnet, sheet + spec §5.6–5.7) found three things. Weights: the bold number in the work's
  day labels and the piece names were medium. Cause: SwiftUI's fontWeight does not act on a UIFont-made font, and
  piece names used the container's 500 role. Fixed (the title role's font). Open: the plates behind a closed group
  are faint or missing, with the next row ~10 pt closer than the golden; the rows above Ev sit up to 12 pt lower
  in group.open.4. Plus row.open's Burs 3 pt high since the light-time goldens. Not chased this step.
- Expected differences (lead): group.*.4, group.*.9, strip.many (picks). Pops: menus TEMP, ask line and sentence
  parts wait for the kit's API.
