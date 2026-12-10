# Design spec: the freeze

The skeleton (`sketches/iskelet/`, build `design/reference/prototype_v13.html`, pass 10 included, stamp `decaf31`)
is the source of truth for how Offload looks, moves and feels. This page says how to read the extracted data and
what derives from what. Numbers live in `design/tokens.json`; this page names them, it does not repeat them all.
Method and acceptance: `docs/native_parity.md`. The why behind each surface: `docs/port_dossier.md`.

## 1. Reading tokens.json

| Key | Holds | Notes |
|---|---|---|
| `source` | build path, stamp | re-extract after any rebuild: `node design/extract.js` |
| `frame` | prototype frame 390 × 780, device list, mapping | 1 CSS px = 1 pt (§2) |
| `color.tokens` | palette (`css`, `srgb8` [r,g,b,a], `p3`) | sRGB authored; P3 is the same colour re-expressed |
| `color.derivedRecipes` / `derived` | state → colour formulas, and the browser's result per area | §3 |
| `type` | sizes, weights, measured roles (px, weight, line height, tracking), font metrics here | §4 |
| `space` `radius` `shadow` `blur` `opacity` `z` `hit` | scales | shadows as layers {x,y,blur,spread,inset,color} |
| `components.home / homeFull / opened / pop` | computed style + rect of every part, light and full day | rects in app pt, origin top-left of the 390 × 780 frame |
| `marks` | the Rafine Yıldız family: 6 areas × 5 states as SVG elements, viewBox 24 | `shapePath` = the bare shape per area |
| `leaf` | calendar leaf geometry and path | §5.5 |
| `background` | shader files, uniforms, colours, tile, quality ladder, time rules | §6 |
| `motion` | every spring (duration, bounce, mass, stiffness, damping, range), stagger, integrator, pop ramps, strip | §7 |
| `sound` `haptics` `impulses` | contact moments | §8 |
| `cssTokens` / `themeTokens` | every `--o-*` property, resolved on the Kil root / as the theme wrote it | completeness, §11 |
| `sites` | every motion call site in core.js with its spring | completeness |
| `copy` | readable Turkish strings in core.js | also `design/copy_tr.json` |

Each block carries `src`: `runtime` (read from the running page), `theme` (Kil's definition, evaluated), `source`
(parsed from code text), `hand` (written in extract.js with a file:line). Generated code: `python3 design/generate.py`
→ `ios/Offload/Offload/Generated/Tokens.swift`, `design/generated/tokens.css|js`. Tests: `python3 design/test_design.py`.

## 2. Frame, scale and safe areas

| Prototype | Native |
|---|---|
| app area 390 × 780 CSS px, no status bar, no home indicator, no Dynamic Island | the safe content rect of the device (e.g. 393 × 852 pt minus 59 top, 34 bottom on iPhone 16/17) |
| 1 CSS px | 1 pt (no scaling of lengths) |
| header top room = 0.35 × H (273 on 780) | 0.35 × safe height, measured from the safe top. Never moves with the load |
| lyric top 0.10 H, bottom 0.25 H; pop top padding = the touched row's y | shares of the safe height; the pop card starts where the row is |
| gutter 16, content width W − 32 (358) | same: 16 pt gutters; widths follow W (361 on 393) |
| home bottom fade: mask 150 → 74 → 14 px from the bottom | same mask over the scroll view, above the home indicator inset |
| light shader works in "design units": 390 wide, H = 390 × h / w | keep: the light's composition is the same on every width |
| goldens: 780 × 1560 px (×2, lossless PNG; ×3 with GOLDEN_DPR=3) | Gallery renders states in a fixed 390 × 780 pt canvas; the simulator shot at ×3 is scaled to the golden by compare.py |

## 3. Colour: palette and state → style

Palette (Kil, "Erik ve kayısı"): ink `#1b151d`, surface `#2e2531`, surface-2 `#2a2130`, surface-3 `#3a3040`,
fg `#f7eee4` / fg-2 `#ddd0d4` / fg-3 `#bbacbc` (lifted from `#ad9fae`, decision log §87) / fg-4 `#857889`, on (text on cream) `#2d2030`, accent apricot
`#f4b08e`; room top `#5c3651`, mid `#2b1e2c`, deep `#0f0a11`; light `#ffbf9e`, glow `#b58ad6`; cream parts
`#efe4d5` (`#f8efe3` → `#e0d3c3`). Lines `rgba(255,240,228,.08 / .15)`. Scrim `rgba(15,10,17,.42)`, stage veil `.34`.

Areas (the area gives shape and colour; its name is written in the area's colour):

| Area | slot | colour | mark shape |
|---|---|---|---|
| okul · Okul | lilac | `#c8acef` | star (5 points, rounded) |
| resmi · Resmi işler | butter | `#efd28d` | crescent |
| ev · Ev | rose | `#eba2ad` | flower (5 + 1 circles) |
| is · İş | sky | `#a9c4ec` | drop |
| kendim · Kendim | sand | `#e3c8a3` | cloud |
| sosyal · Sosyal | apricot | `#f4b08e` | leaf |

**State → colour recipes** (OKLab mix, as CSS `color-mix(in oklab, …)`; `Tokens.Derive.*` in Swift; the table
`Tokens.derivedCheck` holds the browser's result for every area and is reproduced exactly by the Swift and Python mix):

| Role | Recipe | Used by |
|---|---|---|
| plate.ground | surface 88 % + area | every open row, pop card ground (SLAB) |
| plate.tint | area 13 % over transparent, radial 90 × 70 at (26, 50 %) | the warm spot behind the mark |
| stripCard.ground | surface 80 % + area | strip cards |
| piece.ground | surface 92 % + area | pieces of an open group |
| areaName.text | area 75 % + fg | the area word in the detail line |
| mark.open.fill | area | open mark (+ lo/hi gradients, rim, 2 drop shadows) |
| mark.done.fill / check | area 40 % + ink / area 62 % + white | done mark (pressed, tick 2.2 stroke) |
| mark.undated.fill | (area 58 % + fg-3) 62 % + surface | waiting mark: same shape and size, quieter, no lift |
| work.dayDone | area 50 % + surface | done columns of the work band |
| highlight.ground | (area 72 % + fg) 40 % + `#2a1f2c` | "Aydınlık zemin" behind caught words |

Rule: no view holds a state colour. A view asks `style(for: state, area:)`; the state set is
`open · done · undated (waiting) · dropped · share (today's share closed) · passed · soon · quiet · placed`.
Done rows and dropped rows share one quiet well (`rgba(8,4,14,.17)`, inset shadow, r 16, fg-3) and differ only by
mark (pressed tick vs dash) and the title (done plain, dropped struck once in fg-4) and note ("bitti" / "bıraktın").

**Colour management.** Declare every colour as `Color(.sRGB, …)` (generated). Never feed the hex values to a P3
initialiser (that oversaturates). Gradients and mixes are computed in OKLab on the sRGB values, then drawn in sRGB.
The shader writes extended-sRGB values (§6): set the Metal layer's colour space to sRGB, pixel format
`bgra8Unorm_srgb` is not required (the shader encodes gamma itself, as WebGL does).

## 4. Type

Family: the prototype asks for `ui-rounded, "SF Pro Rounded"` first; on iPhone that is SF Pro Rounded, so native
uses `.system(size:weight:design: .rounded)`. Goldens here were rendered in Inter (the Linux fallback): glyph
shapes and widths differ, line boxes do not (tolerance in parity §7).

| Role | pt | CSS weight | line height | tracking | colour |
|---|---|---|---|---|---|
| date | 13.5 | 620 | 17.55 | +.04 em | fg-3 |
| day sentence | 31 | 700 | 35.34 | −.022 em | fg |
| sub line | 16 | 500 | 22.4 | −.003 em | fg-2 |
| section label (BUGÜN, TESLİMLER) | 11.5 | 620 | 14.95 | +.09 em, uppercase | fg-3 |
| day line time / name | 13.5 | 650 / 500 | 18 | | fg / fg-2 |
| row title / detail | 16 / 13.5 | 620 / 500 | 22.4 / 18.9 | | fg / fg-2 (area word 650, area colour) |
| strip card name / bar day | 16 / 13.5 | 620 / 500 | 20 / 18 | | fg / fg-4 (in window fg-2) |
| leaf weekday / day | 8.5 / 17 (small 7.5 / 14) | 800 / 750 | 12 / 17 | +.08 em | on |
| pop sentence facts / ask | 16 | 500 / 620 | 22 | | fg-2 / fg |
| menu part / head / "ya da söyle" | 16 / 13.5 / 13.5 | 620 | 22.4 | | on / `#5b4a58` / fg-3 |
| stage lyric current / earlier | 30 / 20 | 700 | 1.2 | −.01 em | fg-2 / fg-3; caught fg |
| stage line (bot) / hint | 20 / 13.5 | 500 | 1.3 | | fg / fg-3 |

Weights: CSS 500/620/650/700/750/800 map to SF Pro's variable axis with `Tokens.uiWeight` (Apple's named weights
interpolated: 620 → 0.31, 650 → 0.35). Named fallback: 620 → semibold. Line height in SwiftUI: lineSpacing =
role.lineHeight − UIFont.lineHeight; first baseline from the top of the line box = (lineHeight − (ascender − descender)) / 2 + ascender.
Verify metrics on the Mac: `UIFont.systemFont(…).withDesign(.rounded)` capHeight / xHeight per size, compared to
`type.family.metricsHere` (Inter here: cap 0.73, x 0.55 em). A cap-height difference shifts optical centring in
48-pt rows; centre on the line box as the prototype does, never on cap height.

## 5. Components

All rects from `tokens.json → components` (light day, 390 wide). "→" = derives from.

### 5.1 Header (overview)
Top room 0.35 H (spacer, empty: the light lives there). Date (y 273) → 10 gap → sentence (31/700, wraps with
`text-wrap: pretty`) → 8 gap → sub line. Same y light or full (rule: the header never moves with the load). A changed
sentence fades in: opacity .35 → 1, y +.18 em → 0, blur 2 → 0 over 0.336 s (e-enter).

### 5.2 Day line ("the shape of the day")
Closed: one line, 44 tall, y +12 under the sub line: bold time, name, middle dot (sep 18 wide); names drop from the
end, then whole entries fold into "+k"; never ellipsis. Open: rows of 30, time at x 0, name at x 62, length after
the name (+8), free gaps "n sa boş" (gap row 22), "Şimdi" first, "sonrası boş" last; host height = last row + 22.
Motion: every piece is its own element on the `stack` spring; delay = min(160, row × 26) ms from the top when
opening, from the bottom when closing; pieces that fade out leave at once, those that fade in wait for their turn;
the host height runs on the same spring. A tap mid-motion retargets every piece from where it is. No chevron.

### 5.3 Deadline strip and day bar (one plate)
Label "TESLİMLER n" (26 tall). Plate `strip.box`: r 26, padding 12 0, ground surface-2-dark mix with a top sheen.
Cards 152 × 100, r 16, pitch 162 (gap 10), padding 10 12, top row: leaf + (time / area word), then the name (2 lines,
16/620). Two and a half visible; the card crossing the right edge sits back: scale 1 − .035·o, brightness 1 − .16·o,
o = overlap / (0.6 × 162). End card "Hepsi" (hairline, no ground). Bar under the cards: 38 tall, r 10, 9 days
visible (as many as the deadlines reach, 9–31), a dot (8) in the area colour under each day with a deadline; the
window (r 10, `rgba(247,238,228,.08)`) spans the days of the two visible cards, piecewise-linear in the strip position.
**One shared position** drives strip, window and bar offset: drag either (6 pt slop, rubber band ×0.3 past the ends,
velocity over the last 90 ms), release → target = round(pos + v × 0.18), spring `stack`, velocity kept. A day with a
deadline is a button that slides the strip to it. Taps on a card open its thing; a drag never opens. No deadlines: one
quiet line "Bu hafta teslim yok." (golden `strip.none`).

### 5.4 Rows and marks
Row: min height 48 (66 with two lines and a leaf), r 18, mark column 44 (hit 44 × row height), body padding 12 14 12 0,
title 16/620 one line, detail 13.5: area word, then " · " facts. Ground: plate.tint + sheen + plate.ground; shadow
`lift` = inset 0 1 0 rgba(255,240,228,.065), 0 1 1 rgba(8,4,14,.45), 0 10 18 −12 rgba(8,4,14,.8). A quiet row
(undated, kept in today): no ground, inset 1.25 hairline, title fg-2, mark `undated`. Marks: 25 pt drawn in a 24
viewBox; shapes and the five states are path data in `tokens.json → marks` (open = fill + lo/hi radial + rim stroke,
drop shadows 0 1 1 / 0 3 3; done = pressed fill + check `M8.1 12.5l2.7 2.7 5.1-5.6`; undated = quiet fill, softer
light; dropped = dash 12 × 3.4 r 1.7; share = mark at .88 shifted −1, −1 plus a cream tick bead r 5 at (18.6, 18.4)).
Press: the mark squashes 1.08 × .84, +1 y over 110 ms; every tappable presses to scale ≈ .97 on `press`.

### 5.5 Calendar leaf
36 × 40, r 9, cream gradient `#f8efe3 → #e6d9c8`, band 12 tall in the area colour with weekday 8.5/800 +.08 em,
day 17/750, text `on`. Shadow: inset 0 −2 3 rgba(80,50,60,.18), 0 1.5 1.5 rgba(8,4,14,.55), 0 5 8 −3 rgba(8,4,14,.5).
Small leaf (inside pops, the work): 28 × 31, r 7, band 10. Path: `leaf.path`, `leaf.bandPath`. Beside it the time or
"n gün" (13.5/620 fg-2), or "geçti" for a passed deadline. Only things with a deadline have a leaf.

### 5.6 Groups (the stack primitive)
Closed: one 56-tall plate, r 18, darker (surface 74 % + deep); the pile of three marks (front 21 at (12,13), up-right
18 at (26,2) +9°, back-left 17 at (2,4) −8°, back ones dimmer: brightness .9 / .78), name 16/620, count 13.5/620 at
the right. Plates behind: two layers 7 and 13 below, spread −4 / −8, drawn from `pl` (1 closed … 0 open).
Open: the body grows on `stack`; pieces by the measured rule: name fits a square → square (84 tall, span 1 of 4),
else a row; density ≤ 3 full rows, 4–8 half rows, ≥ 9 squares, fitting pieces first; piece r 12, ground
piece.ground, gap 6 (Kil 4), inner padding 0 8 8. Spread: each child from the title's y + 6, scale .94, opacity 0, delay
stagger(i) = min(168, 28 i) ms; gather: farthest first, delay 0.6 × stagger, scale .92; the plates `pl` 1 → 0 slide
under the front plate as it opens. Rows below follow the live height. Goldens: `group.closed/open.2/4/9`.

### 5.7 Work with today's share
Closed: the whole (backing, surface 70 % + deep, r 18 18 0 0, inset 10 from the sides, 59 tall, overlaps the share by
14) shows title 13.5/620 fg-2 over a 6-tall band (one segment per day, flex by hours, r 3: done area 50 %, today
apricot, later dark well) and the leaf at the right; today's share in front (row form, title = current step, detail
"Okul · Dönem projesi · bugün 3 saat"). Open (tap the backing): backing full width, r 20 20 8 8, padding 10 14,
columns 6 + 16 × share-of-largest tall (r 4), labels under (11.5, today in apricot) fade in after 0.4 × d-stack;
the share's top corners 18 → 8 so it reads attached. Everything on `stack`; rows below follow. Golden `work.open`.

### 5.8 Pop, design A (the touched thing comes forward)
Anatomy: head = the row itself (same mark, title, detail, leaf, same ground); under it the share band and its line
when it is a share; then the bot slot (40 at x 18) beside the sentence (x 60, 16/22: facts fg-2, the ask on its own
line in 620 fg); then the menu: one bubble, parts 48 tall, text at x 60 (padding 0 16 0 44), outer corners 22, inner
joins 5, gap 3, cream (`CREAM` gradient), text `on` 16/620, drop shadow 0 10 14 rgba(8,4,14,.45); "ya da söyle"
13.5 fg-3 at x 60. Spacing 4 / 8 / 12 / 16 (talk margin 16, menu margin 12). Card: r 18 (26 with a body), shadow
`popDepth` (0 1 1, 0 30 60 −20). Scrim: rgba(15,10,17,.42) + 16 pt blur over the home.
**Shared-element motion (pass 10, `core_pass10a.md` "For the native build").** One progress p on the `pop` spring:
- a plate carries frame, corners (rt/rb) and ground from the source (measured at the tap; at close, measured at the
  source's *target* form, so after Bitti it lands on the done row) to the card's;
- the source's skin fades 1 − ramp(p, .05, .70); a copy of the source's content fades 1 − ramp(p, 0, .45);
- the card's content fades in ramp(p, .25, .75) and is clipped to the plate's shape (never cut past its corners);
- the sentence and menu: y follows the plate, opacity ramp(p, .35, .85);
- the scrim's opacity = p (blur radius constant, its visibility follows p): **bound to the same p**, both ways.
Close = p → 0 on the same spring from wherever it is. A new tap that replaces a pop: the old one stops and fades
where it is (`quick`). Outcomes apply first, then the card returns into the row's new form. Strip card, piece and
pinned work open the row form of their thing. A tall card is laid out short ("Ayrıntılar" opens it fully); the pop
never scrolls on its own. The menu is actionable ≤ 450 ms after the tap.
Sub-menus: the chosen part becomes a quiet head (40 tall, `#d8cab8`, inset shadow), the next parts grow beneath on
`menu` (height) with each part fading in at 20 + 26 i ms; tap the head = back. Goldens `menu.*`.
**Native requirement (owner, still wrong in the browser; not fixed in JS):** the scrim and its blur are present from
the first visible frame of any surface that comes forward (pop, overview, past, stage, a question) and grow with it;
never late, never missing on the first open. Keep the blur layer alive in the hierarchy at opacity 0; do not insert a
blur view on demand.

### 5.9 Overview, past
Overview: all deadlines as a calendar list by day (day head: name 620 + "n gün" fg-3; rows 48, r 18, mark 44), from
the strip's plate, back into it on `pop`, fading only in the last 30 % (from p .7). Past: weeks of day stacks
(display only), "Önceki hafta" pages slide 18 pt with 30 ms stagger on `stack`. Neither has a close button.

### 5.10 Stage (talking) and the highlight
The home stays, blurred (16 × .6 = 9.6 pt, saturate .9) and dimmed (veil .34): the stage's opacity runs on `scene`
from wherever it is (retargetable). Bot travels to the top left level with the first line (`travel`, path bowed
perpendicular by min(40, d × .08) × arc .5). Phases: listen (hint "dinliyorum" breathing 2.4 s, 30 pt fg-4) →
speak (words arrive 0.24 s each, lyric 30/700; earlier lines 20) → think (1.3–1.8 s; light settles) → ask (the same
menu bubble on the stage) → heard (understood rows: 52 tall, mark, title, "where" at the right) → off, then the tour.
Wait: earlier exchanges by day scroll over the whole stage, the bot and its line are the last item; controls keyboard
+ talk (44, r 22) at bottom right; talk lit only while the mic really listens. Highlight "Aydınlık zemin": a ground
in highlight.ground with round ends grows across the caught block over 0.7 s (e-move); caught words `#fffaf4`; the
rest fg-3. No underline anywhere. Tour: ≤ 5 things at ~0.8 s each, the rest together, ~5 s total; a placed row glows
in its colour for 4.2 s (radial 120 × 70 at the mark, 26 %); any tap or scroll finishes the tour at once.

### 5.11 The bot (parked, §43: port as is)
Design `kil`: clay ball, aspect 1.1, eyes two beads (spacing .31, height .47), apricot, 56 pt; home at bottom right
(318, 700 in the frame), floating line above it (r 22 with a 5 join corner). Moods idle · attend · listen · wait ·
think · speak · sleep; every mood but idle/sleep has an owner (pop or stage) and ends with it; sleep only after 5 min of
real quiet. Blinks every 3–7 s, one double in seven; breath and drift from value noise, never a sine.
**Layer and path rule (native requirement; one rule from scene state):** the bot is always above the scrim. While its
frame intersects a surface's text or choices it is drawn under that surface's layer; in every other frame it is above
it. Its slot is outside the choices by construction (beside the sentence, x 18, above the menu), so it can never come
to rest behind them. Its path to a pop slot runs through the text-free column left of x 60 (the mark axis) and below
the menu, never across words. Acceptance: native_parity §3 "bot".

## 6. The background light and the surface

Files: `design/reference/assets/light_pass.frag.glsl`, `composite_pass.frag.glsl` (exact Kil sources),
`surface_tile_512.png` (RGBA: r clay tooth, g fine grain, b sand specks, a speck hue) and `surface_tile_512_tooth.png`.
The tile is generated in code (kil.js `makeTile`, seed 11, 512², value-noise height field lit from (.48, −.58, .66));
export once as an asset, never regenerate per launch. Sampled nearest, repeat, at composite pixels / 512.

**Algorithm.** Pass 1 (light) at 0.5 × pt resolution (195 × 390 on the frame) into an RGBA8 texture:
1. p = position in design units (390 wide, y down); ty = p.y / H.
2. swell strength sw = uSw (1.12) × (1 + .3 listen) × (1 − .5 think) × local(p); local = 1 + .9 env e^(−|d|²) around the
   last settle impulse (d = (p − pos)/(150 + 22 age), env = smoothstep(0,.9,age) × e^(−max(age−.9,0)/1.3)).
3. Four directional sine waves (angles .35, 2.04, 4.36, 1.13 rad; wavelengths 310, 240, 410, 175 × uSc .95; amplitudes
   .34 .28 .22 .16 × m, m = min(.44 sw, .9); dispersion ω = 2.1 √k) plus a beat wave (.43 rad, 283, .2): their slope
   field g and Jacobian j. Caustic intensity = 1 / max(det(I − J), .15), evaluated twice (warm channel at p − g, cool
   at p − .9 g with scale 1.03), averaged over four offsets (r = 9 + 16 smoothstep(.1,.6,ty), a soft blur).
4. L = (.9 (I.warm − 1), .45 (I.cool − 1)) × mask(ty) × (1 + .12 listen), mask = mix(.15, 1, e^(−ty/.2)).
5. Thinking: L × (1 − .55 think) + (.2, .06) × think × Gaussian pool at (205, 175) σ (200, 150).
6. Store (L × .4 + .35) in rg, n1 = slow value noise in a.
Pass 2 (composite) at device pixels × (Q3 1 : 0.75), capped at 2×: room gradient (top → mid·top → mid → deep at ty
0 / .3 / .6 / 1) + two soft pools (light at (270, −40), glow at (40, 240)); add light Lc = light × L.x + glow × L.y as
col = b + Lc (1 − .6 b); clay tooth: col × (1 + (tile.r − .5)(.14 + .07 la)), la = clamp(1.6 L.x); darken downward
mix(col, deep, .62 e² (3 − 2e)), e = smoothstep(.26, 1, ty); ±0.5/255 hash dither. Warmth uWarm 0 (light toward
(1, .78, .56) by 45 % × warm). Floors 2 (sand) and 5 (velvet) exist; default is 1 (düz kil).
**Time and state.** uT = time × 1.12 + 14; time advances by dt × k, k eases (0.6 s) toward (1 − .92 think) × (.8 at
night) × (.6 when calm: 20 s without input). listen eases in 0.35 s, think 0.6 s. Impulses (8 slots, 4 s life): done,
dropped, whole work, land feed `local`. The background runs at ≤ 30 fps (Kil's cap) while the UI runs at 120.
**Quality ladder** (start Q2): Q3 light 0.75, Q2 0.5, Q1 0.5 at 30 fps, Q0 still frame on events; step down when the
median frame > 18 ms, up after 10 s < 12 ms, one step per 3 s; reduced motion = Q0; hidden = paused.

**Port to Metal.** A SwiftUI shader (`Shader`, `colorEffect`/`layerEffect`, `[[stitchable]] half4 f(float2 position, …)`,
iOS 17+) takes one `Image` argument (`texture2d<half>`) and cannot read another shader's output, so the two-pass
form (a quarter-cost light pass) needs an `MTKView` (UIViewRepresentable) with two render passes; recommended. The
SwiftUI-shader route is a fallback for a single full-resolution pass at about 4–6× the light cost. Line by line:

| GLSL | MSL |
|---|---|
| `precision highp float;` | drop (use `float` in the light maths, `half` only for the final colour) |
| `uniform vec2 uRes…` | one `constant Uniforms& u [[buffer(0)]]` struct, same names |
| `vec2/vec3/vec4`, `mix`, `smoothstep`, `fract`, `exp`, `inout` | `float2/3/4`, same functions, `thread float2&` for inout |
| `gl_FragCoord.xy` (origin bottom-left) | `in.position.xy` (origin top-left): in `ptOf` use `uv` as is, drop `1. − uv.y` |
| `texture2D(uL, uv)` | `uL.sample(linearClamp, uv)` (same uv: both now top-left) |
| `texture2D(uTile, gl_FragCoord.xy / 512.)` | `uTile.sample(nearestRepeat, in.position.xy / 512.)` |
| `gl_FragColor = vec4(…)` | `return float4(…)` from a `fragment` function; render target RGBA8Unorm (light) / drawable (composite) |
| `const float W = 390.` | keep: design units |
| loops none; `hash(gl_FragCoord.xy)` dither | same expression on `in.position.xy` (pattern differs by nothing that matters) |
Keep the 8-bit intermediate (rg = L × .4 + .35) so the quantisation matches; `rg16Float` without the encode is an
allowed later change with its own golden.

## 7. Motion

Model (core.js `springOf`, every spring): mass 1, stiffness k = (2π / d)², damping c = 4π (1 − b) / d. Apple's
`Spring` documentation gives `Spring(duration: 0.5, bounce: 0.3)` → (mass 1.0, stiffness 157.9, damping 17.6): the same
formula, so `Spring(duration:bounce:)` ≡ `Spring(mass: 1, stiffness: k, damping: c)` ≡
`.interpolatingSpring(mass: 1, stiffness: k, damping: c)`; dampingFraction = 1 − b, response = d. Use
`Animation.spring(spring)` (keeps velocity on retarget, like the prototype's channels). Custom drivers (pop p, strip
position, day-line pieces) use `SpringChannel` (generated): semi-implicit Euler at 1/240 s, frame dt capped 0.034 s.

| Spring | d s | bounce | k | c | Used for |
|---|---|---|---|---|---|
| press | .18 | 0 | 1218.5 | 69.8 | press scale ≈ .97 on every tappable |
| quick | .24 | 0 | 685.4 | 52.4 | fades, menu parts, a replaced pop's fade |
| settle | .36 | .08 | 304.6 | 32.1 | row → done/dropped (height, mark fill) |
| pop | .38 | .06 | 273.4 | 31.1 | the pop's progress p, open and close |
| popClose | .30 | 0 | 438.6 | 41.9 | legacy close (pass 10 uses `pop` both ways) |
| stack | .42 | .04 | 223.8 | 28.7 | groups, work, day line, strip position, FLIP of rows that move |
| travel | .62 | .12 | 102.7 | 17.8 | the bot; home scroll carry |
| land | .40 | .15 | 246.7 | 26.7 | a placed thing leaving the bot (from scale .35) |
| menu | .30 | 0 | 438.6 | 41.9 | menu height between levels |
| scene | .48 | 0 | 171.3 | 26.2 | stage opacity (and its veil) |
| carry / scroll | .20 / .70 | 0 | | | reserved |
Stagger 28 ms per item, cap 168; gather × 0.6 farthest first; day line 26 ms per row, cap 160; menu parts 20 + 26 i.
Non-spring fades: reduced motion 0.2 s cross-fade; menu part fade 0.24 s; highlight 0.7 s; placed glow 4.2 s;
listen hint 2.4 s breath; caret 1.1 s. **Interruption:** state commits at once; presentation retargets from the current
value and velocity; a staggered motion not yet started never resolves early; "what arrives on a spring leaves on the
same spring". Frame-by-frame references: `design/reference/motion/*.json` (manifest lists spring and track).

## 8. Sound and haptics
Five sounds at contact moments only, never while the mic listens, one at a time (a new one ducks the old 9 dB), ≥ 250 ms
apart, ±3 % pitch / ±1.5 dB per play, 23–05 −6 dB (held → tick): tick −32 dBFS (Bitti), whole −34 (a work ends), drop
−36 (Bırak), listen −36 (bot tapped, before the mic opens), held −32 (end of placing). WAVs rendered from the
prototype's own synth: `assets/sound_*.wav` (seeded noise). Haptics (`Tokens.Haptic`): tick .55/.25; whole .55/.25 +
.3/.25 at 90 ms; drop .3/.1; listen .45/.4; held .6/.3; land .25/.3; selection (group open/close, Bugün değil) =
UISelectionFeedbackGenerator. Map intensity/sharpness to `CHHapticEvent` transients.

## 9. What the prototype fakes that native must do properly

| Prototype | Native |
|---|---|
| fixed 390 × 780, no insets | safe areas, Dynamic Island, home indicator; header share of the safe height |
| hidden text field for typing | real keyboard with `.scrollDismissesKeyboard`, keyboard-safe stage, no keyboard mic use |
| scroll = browser overflow + mask | `ScrollView` with native deceleration and rubber band; programmatic carry on `travel` |
| springs at the display's rAF (60 Hz) | 120 Hz ProMotion; springs are time-based, same curves |
| `navigator.vibrate` stand-in | Core Haptics transients, prepared generators |
| WebAudio synth | bundled WAVs via AVAudioPlayer / AudioToolbox, ducking under speech |
| prova aid = the voice | SpeechAnalyzer stream; level → listen uniform |
| blur = CSS backdrop-filter (late on first use) | pre-warmed blur from frame 1 (§5.8) |
| fake "now" 14:20 Cumartesi | real clock, midnight roll, time zone |

## 10. Known inconsistencies in the prototype (bugs or undecided; do not copy)

| # | What | Evidence |
|---|---|---|
| 1 | The scrim's opacity is written from p each frame but a CSS transition (.34 s) still sits on it: the real scrim lags p | `motion/pop.open.json`: `o` vs `oi` of `.o-scrim` |
| 2 | The share inside a work loses Kil's area tint: core's `.oli[data-motion] .o-pinned.o-work .o-share` outranks Kil's rule | `components.home.share.background` = plain surface; other rows tinted |
| 3 | Weights: 500, 620, 650, 700, 750, 800 in use, against "one weight step for emphasis" (quality gate 5) | `type.roles` (area word and day-line time 650) |
| 4 | Row type has 2 sizes, but the home has 31 / 16 / 13.5 / 11.5 / 8.5 / 17 (leaf) overall | quality gate 5; §41 asked the leaf's day to be a third size |
| 5 | `popClose` spring still defined; only the legacy pop hook (core.js 721) uses it, the pass-10 driver runs `pop` both ways | `motion.sites` |
| 6 | First backdrop-filter is late (browser) and the bot can end behind the choices (owner) | §5.8, §5.11 |
| 7 | Stack of one: group stacks dissolve, Bekleyenler / day stacks stay "· 1"; menus for later-day rows invented | `sketches/iskelet/QA.md` "Inconsistencies in the rules" |
| 8 | The tile is sampled in composite pixels, so the clay tooth gets finer at Q3 than at Q2 | §6 (pin native to Q2's 1.5 px/pt) |
| 9 | A truly empty day has no data seam; the empty home was never designed | golden `home.closedDay` is the nearest |
| 10 | The highlight ground is meant to follow the area but resolves once at the root (`--kil-hl-ground` uses `var(--o-c)` where none is set): every caught block is apricot-based | `surfaces.parts.highlight` (not in `areaDependent`) |

## 11. Extraction completeness (generated: `python3 design/completeness.py`)

Visual layers: every part is read from the build (`design/surfaces.js`, live element or a probe of the build's own
markup) as its whole computed visual state and emitted as `Tokens.Surfaces.<part>` (ground, fills, shadows, corners,
filters, backdrop, mask, text, strike, border, origin, gap, padding, size, rotation). Area colours are `Paint.role`,
checked against the recipes. Marks: `Tokens.Marks` (shape per area, five state element lists, gradients, press);
leaf `Tokens.Leaf`; bot at rest `Tokens.Bot`; highlight `Tokens.Highlight`; day line `Tokens.DayLine`. Not a token:
the bot rig's per-frame motion (port the rig), the light (Metal, §6), the shared-element choreography (§5.8).

<!-- visual:start -->
| Component | Visual declarations found | Emitted to Swift | Justified, not emitted | Gaps |
|---|---|---|---|---|
| § root / other | 10 | 9 | 1 | 0 |
| §2 / §5.1 layers and header | 12 | 12 | 0 | 0 |
| §5.10 stage | 78 | 72 | 6 | 0 |
| §5.11 bot | 3 | 1 | 2 | 0 |
| §5.2 day line | 8 | 7 | 1 | 0 |
| §5.3 strip and bar | 28 | 28 | 0 | 0 |
| §5.4 rows and marks | 76 | 70 | 6 | 0 |
| §5.5 leaf | 13 | 13 | 0 | 0 |
| §5.6 groups | 28 | 24 | 4 | 0 |
| §5.7 work | 41 | 41 | 0 | 0 |
| §5.8 pop and menu | 68 | 61 | 7 | 0 |
| §5.9 overview, past | 9 | 9 | 0 | 0 |
| **all** | 374 | 347 | 27 | 0 |
<!-- visual:end -->

<!-- completeness:start -->
| What | Found | Covered | Covered means |
|---|---|---|---|
| CSS custom properties (--o-*) | 79 | 79 | tokens.json cssTokens / themeTokens, or set per element at run time (named in the spec) |
| Classes with visual rules | 161 | 161 | assigned to its component section by name (counts per section below); measured parts in tokens.json components |
| Spring / animation call sites | 101 | 101 | each site's spring or duration resolves to a token (motion.springs, d-*); legacy WAAPI hooks Kil never calls count as covered (not ported) |
| Sounds | 5 | 5 | WAV rendered from the prototype's own synth in design/reference/assets |
| Haptic moments | 7 | 7 | Tokens.Haptic in Tokens.swift |
| Pop place, sub-menu step, group pieces (code constants) | 24 | 24 | parsed from core.js by extract.js (motion.popPlace / menuStep / stackPieces), each in Tokens.Motion.PopPlace / MenuStep / StackPieces |
| UI copy strings (tr) in core.js | 210 | 49 | same Turkish text in ios/Offload/Offload/Localizable.xcstrings (the native slice's catalog) |
|   of which test data (not copy) | 105 | 0 | fake things, past and exchanges: fixed Gallery data, not localised |

Classes per section: §2 / §5.1 layers and header 14 · §5.10 stage 33 · §5.11 bot 4 · §5.2 day line 8 · §5.3 strip and bar 15 · §5.4 rows and marks 15 · §5.5 leaf 3 · §5.6 groups 15 · §5.7 work 10 · §5.8 pop and menu 26 · §5.9 overview, past 13 · §6 background 5
<!-- completeness:end -->

Uncovered items are listed by `python3 design/completeness.py --list`. Classes are "covered" when this page or a
measured component names them; the rest are reached through their component (their rules are in the build and in
`components`). Copy: the native catalog holds only the slice's strings so far; the full Turkish list is
`design/copy_tr.json` (English to be written per string, length growth allowed by parity §2).
