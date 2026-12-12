# Bot reactions: state for the next agent (read this first)

Page: `index.html` (artifact https://claude.ai/artifact/TaWYSYKB1W9QLMNhUnRgXz). Five rounds done; the last commit of round 5 is 7313934. A sixth round was started and stopped unfinished on 2026-12-01: nothing of it is committed. Round 6 was redone on 2026-12-10 as the thinking state in `round6.html` (entrances, exits, trigger table); its handoff is the last section of this file.

## Rules (Eren, final)
- No hands, no accessory (DL §58, T73, D79).
- Nothing tilts, bends, appears or leaves toward the z-axis. Flat clay in-plane only. A prop may be DRAWN in a fixed three-quarter view (laptop, cup); it must not rotate in perspective (T73#3, T76#6, D81#9).
- Quality over count. Each prop needs loops of real care: why it looks so, where it sits, how it rests (D79#1).
- The eye may blink, never stays squinted.

## Verdicts so far
- Kahve: liked; slower; cup needs volume (done r5). OPEN: the pour comes from nothing (D81#8).
- Dizüstü: three-quarter view turned to the ball, real keys, trackpad (done r5).
- Büyüteç: two-part, never cuts the eye; search then a "vay" surprise (done r4/r5). Floating hold removed.
- Düşünme: clay cloud liked; bubbles rise from the head to it (done r5).
- Taşıma: pushing from the side is the carry (liked).
- Dinleme, Ferah: kept.
- OPEN: every prop arrives and leaves by lying down/folding: "definitely no" (D81#9). Replace with one natural family (brought in along the floor, or set down from above).
- OPEN, no verdict yet: "Varlık" (presence) section, pick f. The Mac measured the real rest rig: `ios/reports/rest_rig.md`. He also said the bot may grow on the stage (now 1.5× in the app).

## Next round (only after he rules on Varlık or asks): entrances/exits and the pour. One fresh agent, this file as its brief.

## Round 6: the thinking state (handoff for the Mac session)

Page: `round6.html` (self-contained; rounds 1 to 5 stay in `index.html`). Frames: `shots/round6_*.png`.
Feeling: while he waits he sees that the bot is on it, calmly. The wait feels held: never a spinner, never a show.

### Trigger table
Inputs the app has: speech end (t = 0), the first streamed tool name (may be absent), elapsed time, the answer, Reduce Motion.

| t (ms) | What runs | Notes |
|---|---|---|
| 0 | nod (existing) | gaze down 0.75, squash kick; 340 ms |
| 360 | think pose | gaze (-0.75, -0.9), grow 0.93, rot -5°, px -1 (springs `look` / `slow`); from 860 ms a slow sway rot = -5° + 2.4° · noise(t · 0.33) on `slow` |
| 1000 | stage 1: cloud | the round 5 clay cloud; presence on `bub` to 1 (half-formed at ~1350 ms); eyes go between the cloud (0.45, -1.15) and inward (-0.55, -0.85) every 2.4 s |
| 5500 | stage 2: one prop | cloud leaves (presence to 0 on `slow`); at 5700 the bot winds up (rot +3.5° `snap`), at 5820 it launches; the prop is chosen ONCE here and never switched |
| answer | exit | whatever runs is let go at once; the answer text never waits for the exit |

Stage 2 prop by the first tool name: `view` or `thing` → magnifier (it is looking something up); `propose`, any acting tool, or no name yet → laptop. Coffee is NOT in the thinking state (it reads as a break); the page shows it only for Eren's verdict.
Below 1 s nothing but the think mood: with a 2.2 s median turn, most turns would cut a prop. 5.5 s sits just above the normal-turn p95 (5.3 s), so props appear mostly in proposal turns (6 to 9 s).
Reduce Motion: one still pose (gaze (-0.6, -0.8), rot -3°, grow 0.97 on `slow`); no nod, no sway, no cloud, no prop; at the answer back to rest on `slow`.
Offline and held sentences are a different state and never enter this table.

### Entrances and exits (D81 #8, #9)
One family: the bot keeps every prop behind itself. A prop starts at a stow point behind the ball's centre (scaled 0.64 to 0.7 so the ball hides it whole), slides out along one flat in-plane arc to its floor spot, and lands with a squash. It goes back the same way on the same spring. Nothing lies down, folds, fades or grows out of nothing. The coffee arrives already made (no pour).
- Arc parameter u (0 stowed, 1 landed) on spring `toss` (d 0.70 s, bounce 0.20). x = lerp(home, spot, u) (u > 1 slides on the floor); y = lerp(homeY, floor, u) − lift · sin(πu), clamped at the floor; scale = s0 + (1 − s0) · smoothstep(u); in-plane turn = spin · sin(πu).
- Cause: a launch kicks the body (rot velocity −40°/s, squash 0.6) and the eyes follow the prop (gaze (−1.1, 0.75)); a return kicks the body toward it (rot −26°/s); the prop reaching home gives a small squash (0.5).
- Exit gates: the laptop lid below 0.3 open; a prop in front of the ball returns only once it no longer overlaps the ball. The z-layer switches (behind ↔ in front) only while nothing overlaps, so the switch is never seen.
- A cut mid-flight just retargets u to 0: the prop turns back on its arc without landing.
- Measured (1/240 s steps, answer at 9 s): launch 5837 ms, landed 6229 ms, laptop lid open 6754 ms. Exits: laptop 9004 → home 9579 ms (the lid closes first); coffee 9004 → 9433 ms; magnifier 9004 → 9971 ms (the bot rolls back 54 pt first). Cut in flight at 6000 ms: home by 6458 ms. Cloud cut: about 150 ms of momentum, then it shrinks to 55 % and rises 10 pt as one whole while fading; no lone dots.
- Pop check: per-frame bounding-box deltas over every case at 60 fps; the largest prop delta is peak flight speed (about 7 pt per frame), never a jump.

| Prop | home (behind the ball) | spot (floor) | s0 | lift | spin | may go in front |
|---|---|---|---|---|---|---|
| laptop | ball centre +3, 23 above the floor | 72 left of the ball centre | 0.70 | 14 | −12° | no |
| coffee | ball centre, 21 above the floor | 62 left | 0.70 | 16 | +6° | yes (for the sip) |
| magnifier | ball centre, 8 above the floor | 72 left | 0.64 | 10 | −8° | yes (its glass magnifies the eye) |

Units: the sketch's ball is 88 wide and 82 tall; scale by the app's bot width / 88.

### Springs (d = response in s, b = bounce; SwiftUI `.spring(duration: d, bounce: b)`, the skeleton's model)
eye 0.15/0 · look 0.34/0 · move 0.42/0.10 · heavy 0.55/0.20 · soft 0.60/0 · slow 1.00/0 · snap 0.20/0.05 · wob 0.50/0.34 · roll 0.95/0.10 · bub 1.40/0.10 · toss 0.70/0.20 · carry 0.20/0.12 · lag 0.32/0.30.

### Loops while waiting (calm, long pauses)
- Laptop (3.5 s): the eyes read three lines (a hop every 250 ms), look at the keys, four soft key nudges (rot kick −22°/s; a key dips and lights), settle, blink.
- Magnifier (4.0 s): it rolls to the lens (`roll`) and leans its left eye into the glass, which then rides with the eye (`carry`); slow looks, one nudge of 8 pt along the floor and back.
- Coffee (6.2 s): leans and blows (the steam bends), sits back, sips (the cup turns 18°, the level drops 12 %), breathes out.

### What a native prop system needs
- Parts per prop: laptop {base, deck with keys, lid (hinge 0…1), screen, screen light on the bot's face}; magnifier {foot, stem, ring, glass showing the bot's eye at 1.4× when the eye is in it}; coffee {cup body, handle, coffee surface kept level, two steam strands}; cloud {two rising puffs, five lobes, two rising bubbles}.
- Anchors on the bot: the body centre (stow point), a floor spot per prop on the bot's left (relative to the bot, so it moves with the bot), the head top (cloud and bubbles, lagging on `lag`), the left eye (magnifier ride).
- States per prop: stowed → arriving → out (loop) → leaving → stowed, plus a "wants home" flag held until its gates open (lid closed, no overlap).
- One controller per wait: start (at speech end), firstTool(name), answer(), reduceMotion; a cue queue on its own clock that answer() clears; any spring target may change on any frame.
- Z-order: one layer behind the body and one in front; a prop changes layer only when its outline does not touch the body.

## Round 7: props in front of the bot (DL §96, T128)

Page: `round7.html` (self-contained; bot, springs, cup, magnifier, cloud and the side laptop copied from round 6). Frames: `shots/round7_*.png`.
Feeling: while he waits the bot sits at its own little desk: the laptop in front of it, its face lit by the screen. Busy and calm; nothing reaches his words.

### What was drawn
- Stage at real proportions (393 × 852 pt): bot frame centre (gutter + d/2, 0.36 H), d = 67.2 pt; his words at x = 97.4 pt in dim lyric; answer line and rows below (rows rise only once the props are hidden, at most 0.4 s after the answer).
- A new laptop drawing **seen from behind**: base slab, deck (hidden behind the lid except a sliver at its far corner), the lid's back facing us (plum gradient, soft sheen, a plain round mark), a lit rim on its top edge and a blurred spill of screen light over that edge; the face light (`fl`, clipped to the ball) centred on the lid's top. The screen itself is never seen: it faces the bot.
- Two placements: **A** straight in front and low; **B** diagonal toward the words' side (screen turned up-left to the bot). Each: cloud 0.6 s, laptop 1.2 s opening as it lands, cup 6 s, gaze on the screen with a reading loop (3.5 s), put-away on the answer, cut at any moment, Reduce Motion pose. A magnifier variant in front (glass over the right eye, magnifying what is behind it at 1.35×).
- Home: the round 6 beside set on one real job ("Bugüne al", job 3.2 s: laptop from 1.0 s, away on completion, the work's day dots re-spread). A 0.6 s job shows nothing.

### Entrances, exits, layers
- Every prop still starts behind the ball (no scaling: each stow point is chosen so the ball hides it whole, checked against the think pose's grow 0.93–0.97).
- Low props (laptop shut, cup) slide **forward from behind the ball's lower edge** on a short cubic (P0 stow, P1 = stow + (bulge, 16), P2 = spot + (bulge/2, −14), P3 spot), spring `slide` 0.55/0.14; the shut laptop clears the ball's outline at u ≈ 0.72, switches to the front layer there, and only then opens (`heavy`). The lid rising is what overlaps the bot.
- The tall magnifier goes **over the head** (P1, P2 at y = foot − 132), spring `arc` 0.80/0.12; the cloud leaves when it launches; it switches to front at the apex (u ≈ 0.4) where nothing overlaps.
- Put-away: lid shuts on `shut` 0.12/0, the prop switches behind only when its outline is clear, then slides home on `stow` 0.20/0. Measured until fully hidden: **A 237 ms**, B 292 ms (wider footprint); cup hidden at 121–129 ms; magnifier ≈ 410 ms (it goes back over the head on `leave`). An arrival that has begun lands first (≤ 0.4 s, §95); a 1.4 s answer: laptop lands 1.68, home by 1.82.
- Verified per 1/60 s over waits of 1.4, 2.2, 4, 6.2 and 8 s: no prop ever in the front layer while overlapping the ball on its way home; every prop hidden on its first visible frame; no prop point left of 23 pt or right of 89 pt (text column at 97.4 pt); lowest prop point 364.5 pt vs the first row's top at 373 pt.

### Numbers for native (bot units: the bot's viewBox 100, d = 67.2 pt, 1 unit = 0.672 pt = 0.01 d; offsets from the foot (50, 96), x right, y down)

| | A (recommended) | B |
|---|---|---|
| laptop hinge centre | (+3, +24) = (0.03 d, 0.24 d) | (+20, +23) |
| laptop turn (screen toward the bot) | 0.08 | 0.30 |
| laptop size | half width 34, depth 52, base 3.4, lid = depth; floor foreshortening 0.42, verticals 0.9, open 98° | same |
| laptop stow (hinge) | (+1 + 23·turn, −30) | same formula |
| lid top when open | ≈ foot − 19 (covers the ball's lowest ≈ 23 %) | ≈ foot − 18 |
| cup base | (+40, +38), handle left | (−20, +40), handle right |
| cup size | 1.75 × round 6's cup: body 35 wide (0.35 d ≈ 40 % of the ball's width), steam strands 30 long, width 4 / 3.2, peak opacity 0.62 | same |
| cup stow | (0, −12) | same |
| magnifier foot | (+14, +17); stem 52, glass r 17, ring 4.4 | (+28, +16) |
| magnifier stow | (0, −3), launched without the squash (its top would show) | same |
| gaze on the screen | gx 0.05, gy 0.7–0.85 (reading hops ±0.25) | gx 0.42 |
| face light | screen-light radial, rx 40 ry 34 bot units, centred 4 above the lid's top centre, × 0.85 | same |

Times (s after speech end): nod 0, pose 0.36, cloud 0.6 (`rise` 0.55/0.10), eyes to the spot 1.0, launch 1.2 (shove 0.1 s before), laptop lands ≈ 1.68, lid open ≈ 1.89, light on +0.14 after opening, cloud out at launch + 0.6, cup launch 6.0 (lands ≈ 6.46, the bot glances at it and its breath bends the steam, back to the screen after 1.3 s). Reduce Motion: no travel, no cloud; at 1.2 s the laptop is simply there (opacity on `fade` 0.36/0, open, lit), at the answer it fades on `quick` 0.22/0.

### Recommendation
**A.** The light falls on the middle of the face and "sitting behind its laptop" reads best; it keeps the widest gap to the words (8 pt at the cup, 21 pt at the laptop); its put-away meets the 240 ms. B gives a livelier three-quarter laptop and frees the right side, but its cup is squeezed into the left corner and its exit is ~300 ms.

### Still open
- Eren's verdict A or B (the page's question).
- The magnifier's over-the-head route is the one long path; maybe the stage needs no magnifier (lean into the laptop's screen instead).
- At put-away the laptop's far corner shows for one or two frames at the ball's right edge as it slides behind (continuous, not a pop).
- The three home moments (Bugüne al, export, held sentences being processed) need the Mac to confirm which of them really last over 1 s.
- Living bot at rest: ideas only, in the page's notes (glance at a newly added item; shadow breathing with the body; settle a little lower when something is done).


### Verdict on round 7 (2026-12-12, T130)
Approved by Eren once he saw it play ("Tam düzgünmüş ... Ben beğendim"). He did not choose between A and B; the lead builds A. He also wants the props when the bot is idle (§97). Do not show him motion as a sheet of stills again.

## Eyes: the closed eye (T130 follow-up, LEDGER "the closed eye looks like a bug")

Page: `eyes.html` (self-contained; the bot is round 7's, unchanged). Frames: `shots/eyes_*.png` (`eyes_live_lid_sequence.png` is real playback of the pick).
Feeling: a closed eye reads as rest, never as breakage: "I'm here, resting". Closed, it is still clearly an eye: a drawn lid line with weight and round ends.

### The fault today
`ry = 9.6 · o` with `o = max(.07, lid · blink)`, the eye sinking `9.6 · (1 − o) · .45`; closed it is a 11.2 × 1.3 sliver (a minus sign) and the catch light switches off at once when `o < .4`.

### Candidates (all share one path model; the open key is the exact round 7 ellipse)
- **1 Kapak (pick):** the upper lid comes down; its edge goes arch → flat (half) → downward curve. Closed: a ∪ band, 3.0 thick in the middle, round ends. Sleep face.
- **2 Hoşnut:** the lower lid rises from the cheek. Closed: a ∩ band. Content face; wrong for sleep, and its half-closed reads as a grin.
- **3 Kil izi:** Kapak's path, closed band 2.3 thick; past k 0.7 the ink cross-fades into a groove (`--bot-shade` at 0.8) with a lit lip below (`--bot-gloss`, stroke 0.7, opacity 0.42, blur 0.35). Lovely enlarged; at real size the lip is lost and mid-way the colour is muddy.
- **4 Kil kapak:** Kapak's path plus a clay lid filling the open ellipse above the lid edge (vertical gradient to `--bot-shade` 0.55 at the edge, blur 0.7). At real size it is indistinguishable from 1.

### Geometry (eye-local units of the bot's viewBox 100; origin at the eye centre (50 ± 15.5 + 5·gx, 47 + 4.5·gy), y down)
One closed path of four cubics: L → T → R (top edge), R → B → L (bottom edge).
`M L  C L+lu, T−(ht,0), T  C T+(ht,0), R+ru, R  C R+rd, B+(hb,0), B  C B−(hb,0), L+ld, L Z`; mirror: R = (−L.x, L.y), ru = (−lu.x, lu.y), rd = (−ld.x, ld.y).

| key (k) | L | T | B | ht | hb | lu | ld |
|---|---|---|---|---|---|---|---|
| open (0) | (−5.6, 0) | (0, −9.6) | (0, 9.6) | 3.093 | 3.093 | (0, −5.302) | (0, 5.302) |
| Kapak half (0.5) | (−5.7, 0.6) | (0, −0.9) | (0, 9.5) | 3.5 | 3.15 | (1.3, −0.25) | (0, 5.1) |
| Kapak closed (1) | (−6.0, 1.4) | (0, 5.0) | (0, 8.0) | 3.4 | 3.7 | (0.3, −0.65) | (−0.1, 1.0) |
| Hoşnut half | (−5.7, 1.2) | (0, −5.6) | (0, 3.8) | 3.3 | 3.5 | (0, −3.6) | (0, 1.1) |
| Hoşnut closed | (−6.0, 3.6) | (0, −0.5) | (0, 2.5) | 3.7 | 3.5 | (0, −0.95) | (0, 0.85) |

Interpolation: piecewise linear in k through the three keys (0 → 0.5 → 1); every number is lerped, so the shape morphs continuously and never swaps drawings. Native: one `Shape` with `animatableData` = k (or the 20 numbers). Earlier tries with vertical corner handles at half made "horns" (corners poking up) around k 0.75–0.9; the handles above fix that.

Catch light (r 1.7, at (+1.4, y), `--bot-catch` 0.9), clipped by the eye path:
- y = min(max(−4.32, T_y(kh) + 2.2), B_y(k) − r − 0.4), where kh = the HELD closure (without blinks) on spring `look` 0.34/0. So in a blink it stays and the lid covers it; when the lid is held (reading) it settles just under the lid edge and the eye stays alive.
- r = 1.7 · clamp((B_y − T_y − 7) / 3.2); opacity 0.9 · clamp(r / 0.7). It shrinks away as the eye gets heavy (k ≈ 0.6 → 0.75), never pops.

### Timing
- Blink: closure = base + (1 − base) · b; b goes 0 → 1 in 70 ms (smoothstep), held 20 ms, 1 → 0 in 100 ms (smoothstep). Double blink: second one 300 ms after the first starts.
- Reading (laptop): gaze (−0.25…0.3, 0.75–0.85), k → 0.38 on `soft` 0.6/0; hops every ~0.4 s; one blink; back to k 0 when the gaze lifts. This is the lid following the lowered gaze, not a held squint (rule "never stays squinted").
- Side look: gx ±1, gy 0.1, k → 0.45 on `soft`; one blink; back to 0.
- Falling asleep (4.6 s): k 0.3 `slow` 1.0/0 → at 1.1 s 0.6 `drowsy` 1.4/0 (gy 0.35, sink 0.6) → at 2.2 s back to 0.32 `soft` (it resists once) → at 2.6 s 0.72 `drowsy` (gy 0.45) → at 3.4 s 1.0 `drowsy`, sink 1.1, breathing on.
- Sleeping: k 1, gy 0.45; breathing = the ball scaled about its foot (50, 96): sx = 1 + 0.010·s, sy = 1 − 0.016·s, s = sin(2πt / 4.2 s); the closed eye rides the ball.
- Waking (2.6 s): k 0.45 `look` → at 0.40 s 0.7 `eye` 0.15/0 (a heavy flutter) → at 0.62 s 0 `move` 0.42/0.10 with gaze and sink back → blink at 1.5 s.

### Open
- Eren's verdict: ∪ (1) or ∩ (2) for sleep (the page's question). Hoşnut could stay as a second closed shape of the same path for a relieved "done" moment.
- The closed band's tips are soft but not fully round at 1× — fine at @3x in frames, not seen on a device.
- Worlds: Erik, Lamba, Lagün tokens taken from `design/worlds.json` (room + bot); the ink colour per world reads well on all three.
