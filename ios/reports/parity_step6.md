# Parity — step 6 (pops) + home re-compare at the pinned light time

Contact sheet `parity_step6.jpg` (top native, bottom golden): pop.thing, pop.share, pop.strip, pop.waiting. iPhone 18 Pro, crop in crop.txt, light time 0 (uT 14) as the new goldens.

## Pops (compare.py)


Tolerances: docs/native_parity.md. ΔE = CIEDE2000; offsets in pt (candidate → golden).

| state | pass | global offset | frame mean / p95 ΔE | worst region (p95 ΔE, offset) |
|---|---|---|---|---|
| menu.notToday | no | [5, 15] | 12.73 / 85.28 | pop.card (15.56, [0.0, -0.5]) |
| menu.whole | no | [2, -23] | 9.51 / 65.4 | pop.card (44.49, [1.0, 1.5]) |
| pop.closedShare | no | [-16, 24] | 20.04 / 79.36 | pop.card (39.95, [0.0, -0.5]) |
| pop.done | no | [-10, 4] | 7.0 / 71.58 | pop.card (18.11, [0.5, 2.5]) |
| pop.share | no | [-8, 5] | 10.68 / 70.02 | pop.card (40.01, [3.0, 0.5]) |
| pop.steps | no | [1, -11] | 13.85 / 74.45 | pop.card (39.14, [1.0, -1.0]) |
| pop.strip | no | [6, -4] | 10.09 / 78.51 | pop.card (78.98, [2.5, -1.0]) |
| pop.thing | no | [1, 5] | 15.95 / 84.76 | pop.card (19.7, [0.0, -0.5]) |
| pop.waiting | no | [5, 15] | 8.82 / 81.1 | pop.card (15.56, [0.0, -0.5]) |

## Home at the pinned light time (compare.py, 25 states run before the pop fixes; home layers unchanged since)


Tolerances: docs/native_parity.md. ΔE = CIEDE2000; offsets in pt (candidate → golden).

| state | pass | global offset | frame mean / p95 ΔE | worst region (p95 ΔE, offset) |
|---|---|---|---|---|
| home.closedDay | no | [3, -2] | 3.26 / 14.96 | over (64.72, [1.0, 3.0]) |
| home.full | no | [3, -2] | 3.42 / 15.47 | over (66.35, [2.5, -2.0]) |
| home.full.mid | no | [2, -9] | 5.87 / 40.52 | pin:donem (60.18, [-2.0, 3.0]) |
| home.light | no | [3, -2] | 3.28 / 14.84 | over (65.7, [3.0, 1.0]) |
| home.light.scrolled | no | [0, -1] | 4.02 / 18.93 | burs (55.39, [-1.5, -1.5]) |
| row.done | no | [2, 17] | 6.74 / 40.05 | burs (26.16, [-0.5, -3.0]) |
| row.dropped | no | [6, -7] | 6.93 / 40.37 | staj (35.0, [0.0, 0.0]) |
| row.open | no | [1, 16] | 6.59 / 41.93 | burs (59.11, [0.0, -2.0]) |
| row.waiting | no | [1, 16] | 5.35 / 30.05 | pasaport (13.25, [1.0, -2.0]) |
| share.closed | no | [3, -2] | 3.72 / 17.05 | pin:donem (30.52, [-2.0, 1.5]) |
| strip.end | no | [3, -2] | 3.07 / 13.22 | dl:bar (32.16, [-3.0, 1.5]) |
| strip.many | no | [3, -2] | 3.42 / 14.66 | dl:bar (56.33, [-2.0, 1.5]) |
| strip.none | no | [3, -2] | 3.01 / 12.44 | dl (21.37, [-1.5, 2.0]) |
| strip.one | no | [3, -2] | 3.35 / 14.37 | dl:box (44.67, [-3.0, 2.0]) |
| strip.pos1 | no | [3, -2] | 3.44 / 15.59 | dl:box (46.37, [-3.0, 2.0]) |
| strip.pos2 | no | [3, -2] | 3.3 / 15.35 | dl:box (33.92, [-2.5, 2.0]) |

## Pop motion (compare_motion.py vs design/reference/motion/pop.open|close.json)

```
== pop.open
.o-pop-plate                 y  span    4.06  worst   0.60 pt (14.8 %)  settle native 16 / ref 12 frames  onset latency  71 ms  FAIL
.o-scrim                     oi span    0.96  worst   0.14  (14.2 %)  settle native  5 / ref  5 frames  onset latency  81 ms  FAIL
== pop.close
.o-pop-plate                 y  span    4.05  worst   0.75 pt (18.4 %)  settle native 20 / ref 12 frames  onset latency  37 ms  FAIL
.o-scrim                     oi span    0.96  worst   0.19  (19.5 %)  settle native  6 / ref  5 frames  onset latency  45 ms  FAIL
```

## Reading
- Pop card (the head plate) where design and data agree: pop.thing 3.4 / 19.7, pop.waiting and menu.notToday
  2.8 / 15.6, offsets ≤ 0.5 pt. The independent review's two sure findings are fixed: the quiet head now comes
  forward as a solid pop plate, and "ya da söyle" sits in its 40 pt box.
- Pop frames stay high (mean 7–20, p95 65–85): the menus differ by design (native shows the core's choices,
  Bitti / Bugün değil / Bırak, the goldens the prototype's own: Yeni tarih, Tarihsiz kalsın, Bugüne al, Daha az
  yaptım, Bütün iş…, and sub-menus), so the column has another height and another card y. The ask line (bold) is
  missing natively, and the share's work band is not drawn in the pop head yet (pop.share, pop.closedShare,
  pop.steps). Expected differences until the lead rules on menus.
- Home with the light pinned: frame mean 3.0–3.4 / p95 12–15 on home.light, home.full and strip.*. Global [3, −2]
  is still there. Text-only region: day line `shape` [0.5, 0.0]. Lit region: header `over` [3.0, 1.0] (home.light),
  [2.5, −2.0] (home.full). The text that has the light behind it moves, the text that has none does not.
- Pop motion: the plate's y follows within 0.6 pt of its 4 pt lift. The scrim runs on p (native = p exactly, ruling
  1); the worst gap with the recording's `oi` is 0.14 because the simulator delivered frames irregularly
  (samples at 69, 120, 136, 219 ms…): it draws two copies of the home with Canvas plates plus a 16 pt blur. The
  recording's p is the ideal pop spring (0.041, 0.121, 0.218 vs 0.041, 0.125, 0.227). Needs the device and step 9's
  frame-time numbers; a single blurred layer (snapshot or a UIVisualEffect-backed blur) is the likely fix.
- Expected differences per the lead: group.*.4, group.*.9, strip.many (picks), not run in this step.
