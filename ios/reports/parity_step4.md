# Parity — steps 3 + 4 (home from fixtures, the Metal light and surface)

Contact sheet `parity_step4.jpg` (top native, bottom golden): home.light, home.full, row.waiting, row.done, strip.pos2, strip.none. iPhone 18 Pro / iOS 27.2, Turkish, light still at time 0, compare.py unchanged.


Tolerances: docs/native_parity.md. ΔE = CIEDE2000; offsets in pt (candidate → golden).

| state | pass | global offset | frame mean / p95 ΔE | worst region (p95 ΔE, offset) |
|---|---|---|---|---|
| home.closedDay | no | [3, -4] | 8.23 / 33.17 | over (67.39, [1.5, 2.5]) |
| home.full | no | [3, -4] | 6.82 / 31.0 | over (69.23, [3.0, 0.5]) |
| home.full.mid | no | [2, -7] | 6.37 / 40.23 | pin:donem (60.6, [-2.0, 3.0]) |
| home.light | no | [3, -4] | 6.23 / 29.26 | over (68.1, [3.0, 2.5]) |
| home.light.scrolled | no | [0, 1] | 5.82 / 30.96 | burs (53.97, [-1.5, -2.0]) |
| row.done | no | [2, 5] | 6.14 / 28.19 | burs (8.59, [-1.0, 0.5]) |
| row.dropped | no | [6, 11] | 7.99 / 41.52 | staj (31.53, [0.0, 2.5]) |
| row.open | no | [0, 5] | 5.33 / 25.93 | burs (9.41, [1.0, 1.0]) |
| row.waiting | no | [0, 5] | 4.99 / 19.48 | pasaport (46.7, [2.5, 3.0]) |
| share.closed | no | [3, -4] | 8.29 / 33.32 | pin:donem (68.54, [-2.0, -1.5]) |
| strip.end | no | [3, -4] | 7.49 / 28.88 | dl:bar (34.51, [-3.0, -1.0]) |
| strip.many | no | [3, -4] | 7.92 / 30.83 | dl:bar (57.14, [-1.0, 1.5]) |
| strip.none | no | [3, -4] | 6.36 / 25.27 | dl (24.0, [-3.0, 2.5]) |
| strip.one | no | [3, -4] | 6.79 / 30.42 | dl:box (47.37, [-3.0, -1.0]) |
| strip.pos1 | no | [3, -4] | 7.92 / 32.03 | dl:bar (56.05, [-3.0, 1.0]) |
| strip.pos2 | no | [3, -4] | 7.8 / 31.34 | dl:bar (47.43, [-3.0, 1.0]) |

## Per region (mean / p95 ΔE, offset pt)

| state | region | mean | p95 | offset |
|---|---|---|---|---|
| home.closedDay | frame | 8.23 | 33.17 | [0.0, 0.0] |
| home.closedDay | over | 10.94 | 67.39 | [1.5, 2.5] |
| home.closedDay | pin:donem | 10.58 | 50.33 | [1.0, -3.0] |
| home.full | dl:box | 6.17 | 49.25 | [-3.0, -1.0] |
| home.full | frame | 6.82 | 31.0 | [0.0, 0.0] |
| home.full | over | 11.25 | 69.23 | [3.0, 0.5] |
| home.full | shape | 4.21 | 13.52 | [0.5, 0.5] |
| home.full.mid | burs | 5.65 | 53.8 | [-1.0, -2.0] |
| home.full.mid | frame | 6.37 | 40.23 | [0.0, 0.0] |
| home.full.mid | pin:donem | 11.1 | 60.6 | [-2.0, 3.0] |
| home.full.mid | stack:g:Ev | 3.78 | 22.58 | [-2.5, 0.0] |
| home.light | dl:box | 5.87 | 47.26 | [-3.0, -1.0] |
| home.light | frame | 6.23 | 29.26 | [0.0, 0.0] |
| home.light | over | 10.47 | 68.1 | [3.0, 2.5] |
| home.light | pin:donem | 15.34 | 56.01 | [-1.0, 3.0] |
| home.light | shape | 3.88 | 13.5 | [0.5, 0.5] |
| home.light | share:donem | 18.11 | 56.38 | [0.5, 3.0] |
| home.light.scrolled | burs | 6.14 | 53.97 | [-1.5, -2.0] |
| home.light.scrolled | frame | 5.82 | 30.96 | [0.0, 0.0] |
| home.light.scrolled | stack:g:Ev | 2.26 | 4.97 | [-0.5, -0.5] |
| home.light.scrolled | staj | 7.47 | 48.44 | [1.0, 2.5] |
| row.done | burs | 4.53 | 8.59 | [-1.0, 0.5] |
| row.done | frame | 6.14 | 28.19 | [0.0, 0.0] |
| row.dropped | frame | 7.99 | 41.52 | [0.0, 0.0] |
| row.dropped | staj | 8.62 | 31.53 | [0.0, 2.5] |
| row.open | burs | 2.17 | 9.41 | [1.0, 1.0] |
| row.open | frame | 5.33 | 25.93 | [0.0, 0.0] |
| row.waiting | frame | 4.99 | 19.48 | [0.0, 0.0] |
| row.waiting | pasaport | 8.0 | 46.7 | [2.5, 3.0] |
| row.waiting | staj | 11.15 | 41.41 | [-1.0, 2.0] |
| share.closed | frame | 8.29 | 33.32 | [0.0, 0.0] |
| share.closed | pin:donem | 19.67 | 68.54 | [-2.0, -1.5] |
| strip.end | dl:bar | 6.14 | 34.51 | [-3.0, -1.0] |
| strip.end | dl:box | 4.09 | 31.48 | [-3.0, 2.5] |
| strip.end | frame | 7.49 | 28.88 | [0.0, 0.0] |
| strip.many | dl:bar | 8.88 | 57.14 | [-1.0, 1.5] |
| strip.many | dl:box | 5.87 | 43.23 | [-3.0, -1.0] |
| strip.many | frame | 7.92 | 30.83 | [0.0, 0.0] |
| strip.none | dl | 3.66 | 24.0 | [-3.0, 2.5] |
| strip.none | frame | 6.36 | 25.27 | [0.0, 0.0] |
| strip.one | dl:box | 5.75 | 47.37 | [-3.0, -1.0] |
| strip.one | frame | 6.79 | 30.42 | [0.0, 0.0] |
| strip.pos1 | dl:bar | 6.94 | 56.05 | [-3.0, 1.0] |
| strip.pos1 | dl:box | 6.21 | 49.33 | [-3.0, -1.0] |
| strip.pos1 | frame | 7.92 | 32.03 | [0.0, 0.0] |
| strip.pos2 | dl:bar | 6.44 | 47.43 | [-3.0, 1.0] |
| strip.pos2 | dl:box | 5.59 | 44.9 | [-3.0, -1.0] |
| strip.pos2 | frame | 7.8 | 31.34 | [0.0, 0.0] |

## Reading
- With the light in, the whole-frame mean ΔE went from 11–17 (flat ground) to 5–8. No state passes yet.
- The frame's p95 (29–41) is the light itself: the goldens were taken at a light time that is not recorded, and the
  caustics move, so the same pixels are not lit. Spec §7 says the light is diffed only at the same uT. **Needed:**
  the golden's light time per state (`st.time` at capture) in the manifest; the Gallery takes `-lightTime <s>`.
- Region offsets are within ±3 pt everywhere, and the regions with little light behind them (day line `shape`,
  stack:g:Ev, staj) are at 0.5–1 pt. The ±3 pt readings sit where text differs (SF Pro Rounded vs Inter: line
  breaks such as "Calculus ödev seti") or where the moving light dominates the region.
- High p95 inside regions (40–70) comes from text edges (accepted, §7) and from the light showing through
  translucent plates.
- Data issue (lead): in `day_light.json` the things the prototype keeps in today (Staj maili, Pasaport) have no
  `pickedFor`; dus/masa/fizik/sticker/haftalik do. So natively Staj and Pasaport sit in Bekleyenler (4 instead of 2) —
  visible in row.waiting.
- Not built: "Dün dört şey kapandı", the day line's open form, open groups and work (step 7), the past.
