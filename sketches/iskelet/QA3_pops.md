# QA3 — pops audit (frozen file `.qa3/snapshot.html`)

Measurements only. Scripts: `.qa3/pops/` (`lib.js` harness, `scenarios.js`, `run.js` base open/close, `run2.js` interrupts / sub-menus / outcomes, `analyze.js`, `analyze2.js`, `rt.js` real-time check, `agg.js`, `summ.js`). Raw per-frame data: `.qa3/results/pops/*.json` (149 files). Screenshots: `.qa3/shots/pops/` (189 files; contact sheets named `sheet-*.png`).

## How it was measured

- Deterministic frames: Playwright fake clock, one step = 16 ms, every step sampled (rect, 4 radii, clip-path visible height, own and effective opacity, computed background colour/image, box-shadow, filter, backdrop-filter, z-index, transform) for the pop card, head, head children, sentence, menu, bot, scrim, home, the touched element and the pin/work back. Frame -1 is the instant after the tap, before any step.
- CSS transitions and WAAPI run on the wall clock, so their playback rate was set to match the 16 ms frames (pace 70 ms/frame style runs, 170 ms/frame pixel runs). With 3-4 runs in parallel 12-24 % of frames in the 360/430 style runs overran the 70 ms budget; scrim numbers from those runs are approximate. The 390 pixel runs and the real-time run (`results/pops/rt.json`, no fake clock) agree with them (see C).
- Pixel colour: a screenshot per frame, 3x3 patch means at the head's top-middle (P0) and right-middle (P1). Per frame RGB is in `results/pops/390-*-pixel-base.json` (`phases.*[].px`).
- Screenshots at 0/25/50/75/100 % of the open and of the close motion (percent of the measured settle time) for: share-donem-open (light), share-donem-closed, share-deadline, share-done, pin-edge-closed, row-quiet, waiting-light, strip-card (Fizik), strip-card-donem, piece-full, piece-square. The shot runs use a different pacing than the pixel runs; where a shot and the per-frame data disagree on CSS/WAAPI timing (talk text in close-25/close-50 sheets), the per-frame data is the number to trust.
- Covered: 28 scenario × load combinations at 390 (pixel + style), 360 and 430 (style), reduced motion at 390, row placed at phone y = 70 / 660 / 710, interruption at 25/50/75 % (open→close and close→reopen) and two five-rapid-tap sequences for 8 scenarios, sub-menus (share: Daha az yaptım…, Bugün değil, Bütün iş…; piece: Bugün değil → Bir gün seç), closing from the head and from outside, outcomes (Bitti, Bırak) and reopening.
- Not reachable / not covered: pop of the pin edge while the work is open (the pin's edge is the work back there; a tap toggles the graph, no pop). A strip card that only peeks at the screen edge (tested after sliding the strip with the day bar). 9 or more squares only at 390/430 (at 360 the chosen key was a full row). Widths ≠ 360/390/430 and scroll positions at 360/430 not run.

## Findings by root cause

Severity: blocker = app unusable, major = visible in normal use, minor = only measurable or momentary. No blocker was found.

### A. The head card is not the touched element (size, shape and content snap at frame 0) — major

The card has no width channel and starts at the clip height `max(24, from.h)`; it is 358 px wide from frame 0 whatever was touched.

| # | Case (steps) | Measured at frame 0 (card vs touched element) | Close | Evidence |
|---|---|---|---|---|
| A1 | Strip card Fizik/Kira/Dönem: home, tap a card in the deadline strip | card 358×66 vs strip card 152×100: width +206 px at 390 (+176 at 360, +246 at 430); for Kira the visible height is 66 vs 100 (−33.7 px) at 360/390/430; strip card disappears (opacity 0) the same frame | last card frame still 358 wide over the day bar and the neighbouring cards, hand-over to the 152 px card on the next frame (`dw` +206 at the last frame) | `shots/pops/sheet-strip-card.png`, `sheet-strip-card-donem.png`; `results/pops/390-strip-card-*` |
| A2 | Piece, half row (6 things in an open group): tap `dus` | card 358 vs piece 169: +189 px (360: +174, 430: +209) | same at the end | `390-piece-half-packed-*` |
| A3 | Piece, square (10 things): tap `x20_0` | card 358×66 vs 83×84: +275.5 px width and −17.7 px visible height at 390; +305.5 / −17.7 at 430 | last frame −17.7 high | `390-piece-square-packed-*` |
| A4 | Full piece, waiting thing in Bekleyenler, thing in a later-day stack, done piece: tap row | card 358 vs row 342: +16 px at 360/390/430, left edges equal, so the card's right edge is 16 px past the neighbours (x 382 vs 366) | same | `shots/pops/sheet-piece-full.png` (open-0, close-75/100) |
| A5 | Past days: tap the last line "Dün … kapandı" | card 358 vs line 141: +216.7 px at 390 (+186.7 at 360, +256.7 at 430) | | `390-past-light-pixel-base.json` |
| A6 | Pinned card edge (work pop, work closed): tap x = pin.left+2 | source is the pinned card (work back + share, 358×120); head is the share row only. Frame 0: "Dönem projesi" title, "6 gün" and the CUM 4 leaf are gone (pin opacity 0), head reads "Literatür özeti"; head 66 high in a 120 high source (dvisH −2 at light) | close lands on the pinned card with the same swap | `shots/pops/sheet-pin-edge-closed.png` |
| A7 | Strip card named "Dönem projesi" (strip slid with the day bar "Cum"): tap | head title is "Literatür özeti" (the share), not the touched card's text; wide card 358 over a 152 card | | `sheet-strip-card-donem.png` |

Screenshot-confirmed only on A4: the card's top-left head text for pieces has the second line ("Ev") clipped at the first frames (see D).

### B. Colour / tone mismatch between the touched element and the head — major

The card ground is always `radial-gradient(90px 70px at 26px 32px …), SLAB()` over `oklab(0.3412 …)`. Every source whose own ground differs from that shows a step at the tap and again at hand-over (the card's colour is constant across frames; the change is at frame -1→0 and at the last card frame → row). Pixel RGB at P0 / P1 (head top-middle / right-middle), 390, light day unless noted; Δ = max channel difference:

| # | Source (steps) | Row at rest (P0 / P1) | Card (P0 / P1) | Δ origin | Δ hand-over |
|---|---|---|---|---|---|
| B1 | Pinned card edge, work pop ("Dönem projesi" work back, bg oklab 0.2423 → rgb≈42,34,44) | 42,34,44 / 67,57,74 | 68,57,74 / 65,54,72 | 30 / 3 | 30 / 3 (light and packed) |
| B2 | Strip card, lilac (Dönem, Fizik): strip card ground is `color-mix(surface 80 %, area)`, oklab 0.3822 | 84,71,91 / 79,66,87 | 68,57,74 / 65,54,72 | 17 / 15 (Dönem), 16 / 18 (Fizik) | same |
| B3 | Strip card Kira (sand, oklab 0.3983) | 90,78,77 / 85,73,73 | 72,61,66 / 67,56,61 | 18 / 18 | 18 / 18 |
| B4 | Quiet / waiting row (staj, pasaport, Bekleyenler members): transparent ground + 1.25 px ring | home behind (e.g. 44,28,47 / 52,36,50; 38,30,40 in packed) | 72,61,65 / 67,56,61 (oklab 0.3509) | 33 / 20 (light), 33 / 28 (packed Bekleyenler) | 31 / 13, 33 / 28 |
| B5 | Done row (`o-done`, ground rgba(8,4,14,.17)), closed share (Geri aç) | 33,26,35 / 33,26,36 (piece done), 29,23,33 (share) | 71,56,68 / 67,51,64; 68,57,74 / 66,55,72 | 38 / 34 (piece), 41 / 11–23 (share) | 39 / 34, 41 / 18–23 |
| B6 | Pieces inside an open group (full, half, square), later-day rows: pieces are darker (oklab 0.3202 / 0.3250) than the card (0.3404 / 0.3477) | 64,51,63 / 60,47,59 | 72,56,68 / 67,51,64 | 8 / 8 | 8 / 8 |
| B7 | Deadline overview: strip plate (oklab 0.2448) → card `#2a2130` (42,33,48) | 44,36,46 / 64,54,71 | 50,41,55 (top gradient) → 42,33,48 | 9 / 21 | 1 / 1 |
| B8 | Past line (transparent) → card | 22,15,23 / 74,65,75 | 50,41,55 / 41,32,47 | 32 / 25 | 3 / 55 |

Matches (Δ ≤ 6): Dönem share with the work closed (Δ 0 / 2-3) and with the work open (Δ 0-1 / 2-3), Fizik share (Δ 4-6), passed row Burs formu (Δ 0), all at P0/P1 and across all frames (max frame-to-frame step 1). The card ground itself never changes during a motion (computed `background-color` and `background-image` identical in every frame of every scenario).

Inside the open work (share attached): work back is oklab 0.2423 (≈ rgb 30,22,34) against the share's 0.3412 (68,57,74); the back's bottom radii are 8 while the share is lifted, and the pin keeps its 177 px height (share opacity 0 on frame 0, back stays 107.8 high): a 66 px empty hole under the dark plate while the pop is open and on the first/last close frames (`results/pops/390-share-donem-open-light-pixel-base.json`, `els.pinb/els.pin/els.pinshare`). Minor, seen blurred behind the scrim.

### C. Home unblurs before the card is back — major (all pops)

On close the scrim falls below 0.2 at frame 1-5 (16-80 ms) while the card is still far from its row:

- share-donem-open 390 light: frame 3, scrim 0.12, card 42.8 px from its row (8 frames in this state); packed: frame 2, 0.16, 52.1 px.
- share-deadline: frame 3, 0.16, 154 px (13 frames). strip card: frame 1, 0.11, 386.7 px (18 frames). Kira strip card: 29 frames. overview: frame 3, 428.8 px; past: frame 5, 522.2 px.
- Row near the bottom (row at phone y 660 / 710, card rises ~300-400 px): scrim < 0.2 for 12-14 frames with the card 137-237 px away.
- Real time, no fake clock (`rt.json`): share-donem-open scrim < 0.2 at 123 ms after the tap with the card 80 % of the way home; strip card 43 ms, 65 %; card gone at 466 ms / 589 ms.
- On open the scrim reaches 0.9 in about 6 frames while the card needs 25 frames; no flash on open.
- Close then reopen at 50-75 % (piece-full, overview, strip): scrim is 0.00-0.05 at the second tap, the new card rises over an unblurred home for 4-5 frames before the scrim returns (`results/pops/390-*-int.json`, run `c2o-50`, `c2o-75`; `shots/pops/sheet-int-c2o50.png` frame f0).

Sentence on close (share, piece): `talk` effective opacity 0.40-0.49 at close frame 2 while scrim 0.24-0.32, 0 at frame 5. Three frames of text over a nearly sharp home. The contact sheets (slower pacing) show it longer; use the numbers.

### D. Head text cut by the clip — major (pieces, 360/390/430)

Piece rows are 48 px; the head is 66 px with a two-line text. Clip starts at 48: meta line ("Ev") bottom at 254.5 vs visible bottom 248.5 (6 px cut) in 5 samples on open; on close 16 samples, from frame 9, cut by 0.4-1.1 px growing to 6 px at the end. Half row and square the same. `shots/pops/sheet-piece-full.png` (open-0, close-100).

### E. After an outcome the card lands off the row's new form — major

Steps: open a small row, Bitti or Bırak. Pop closes into the changed row.

- Quiet row (staj) and waiting row: last card frame is 19.1 px above and 18.3 px taller than the done/dropped row (card 66, done form 48).
- Share (Bitti): last frame 16.7 px taller than the done share; no vertical offset.
- Piece (full): matches within 0.4 px, width +16 (as A4).
- Re-open of the done/dropped row ("Geri aç" menu) then close: clean, state home, no ghost.
- The share's top-level menu has no Bırak: Bırak is under "Bütün iş…" (parts: Hepsi bitti / Bırak). "Bugün değil" on a share acts at once (parts become "Geri aç"), no Yarına / Bir gün seç / Sonra step; the pop then closes into the pin card at dy −54 px, dvisH −11.9 (card lands at the pin's top, not at the share's old place).

### F. Detached closing card keeps travelling while it fades — minor/major by case

Close, then tap again at 25-75 % (or rapid taps): the old card moves to the ghost layer and fades 0.91 → 0 in 24-41 frames. Largest per-frame move of the ghost: rows and shares 0.1-3.2 px (stays where it is); strip card 12.1-13.5 px, overview 13.1 px, past 20.2-25.6 px (major, it keeps travelling toward the strip/line while fading, over a new card).

### G. Reduced motion leaves state behind — minor

390, reduced motion: after any pop closes, `.oli` keeps `data-bot-behind=""` and the bot's z-index is 20 instead of 40 (still the hit target at its centre). Without reduced motion the attribute is removed. Cross-fades otherwise: origin offsets (dx up to −94, dy −3…−5) are expected there.

### H. Fast travel, not snaps — minor (information)

No single-frame step (neighbour rule) in any scenario: card y/height/radius follow a spring. Largest per-frame moves: overview 33.9 px y / 48.2 px visible height, past 57.4-61.6 px y, share-deadline 17.3 px visible height, strip card up to 16.7. Radii morph smoothly (e.g. 8 → 26 over 25 frames for the attached share, max 1.9 px per frame).

## What passed (no finding)

- Console: no warnings or errors in any run (GL driver notes filtered).
- Z-order: the card is the top element at its centre/left/right on every open frame (except 8 frames at 430 where the sample point was outside the viewport); choices never covered; the bot rectangle never overlaps the menu in front (0 frames in all base runs, `data-bot-behind` set during travel).
- Origin position: dx and dy within 0.1 px for rows, shares, passed row, pin; share lifts 4 px (y 200.2 → 196.0) and its attached top radius 8 → 26 on the pop spring; lands within 0.4 px of the row's height (dy within 0.1) for rows, shares, pin (−2 at light), overview.
- Radius: first-frame radius equals the touched element's (18/18, 16/16, 12/12, 8/18 for the attached share) in every non-reduced run.
- Card colour of the touched thing itself during flight: constant in all frames.
- Interruptions (8 scenarios, 25/50/75 %, rapid ×2): final state always home with no `.is-lifted`, ghosts, cards or inline-style residue (DOM style/class diff vs before open: empty except reduced motion `data-bot-behind`); reopen rest geometry identical to a clean open (Δ 0) for rows, shares, strip card, piece; overview/pin reopen at the box/pin centre taps a child (strip card / share) by design, not compared; the past pop ends open after reopen, closes with one outside tap (harness's final close only handled `pop`).
- Close from sub-menu level 2/3 and from the head: card does not move when the menu changes (shift 0 px), menu bottom within the screen at the deepest step, close lands on the row (dy 0, dvisH 0.4).
- Row near the top (phone y 70): card rests 4 px above the row; row near bottom: card rises to y 307-359; half under the bot (row y 710): no overlap flag.
- Touched element rect before/after: identical (≤0.5 px) in every non-reduced run.
