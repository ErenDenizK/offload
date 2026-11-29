# İskelet — the theme contract

A theme dresses the shared structure. It decides material, light, type, edges,
depth, motion character and the bot's form. It never decides what exists, in
which order, what a touch does, the three endings, the stack primitive, the
stage sequence, or the copy (see `SPEC.md`, "What a theme may and may not
change"). You can write a theme from this file alone; you do not need to read
`core.js`.

## 1. Registration

One file `theme-<name>.js` (or `themes/<name>.js`). `build.py` picks it up.

```js
OLI.theme({
  id: 'mist',            // unique, [a-z0-9-]
  name: 'Sis',           // shown in the theme picker
  tokens: { … },         // §2, CSS custom properties without the "--o-" prefix
  css: `…`,              // §3, skins on stable class names
  background: { fragment, paint2d },          // §4, optional: the engine (or create(layer, ctx), legacy)
  bot: { params: {design, color}, skin },     // §5, optional (core's rig); or bot.create (legacy)
  marks: { render(slot, state, o) { … } },   // §10, optional: draws the marks
  motion: { springs: {…}, character: {…} },   // §6, optional: tune the spring runtime
                                              //   (or legacy hooks: settle(el, from) { … }, …)
  words: { listening, typeHint, botLabel },   // §7, optional
  sound: { body, bright, air, decay, held },  // §9, optional timbre
  notes: `…`                                  // optional: the theme's own notes, Turkish, plain text;
                                              //   blank lines split paragraphs; shown in the shell's "Notlar"
});
```

Registering again with the same id replaces the theme. Themes may register
before or after `OLI.mount`; the picker listens to the `oli:themes` window
event.

```js
const app = OLI.mount(containerEl, {theme: 'mist', load: 'light'});
app.setTheme('duz');            // live switch: tokens, css scope, background, bot, motion
app.setLoad('packed');          // 'light' | 'packed', resets the data
app.reset();                    // back to the first moment
app.aid();                      // prototype only: run the stand-in for your voice (see below)
app.destroy();                  // stops the loop, removes listeners and the DOM
app.state;                      // {scene, phase, busy, turn, bot} for tests
```

The prototype aid ("prova · konuşmuş gibi yap") is not part of the app and core
draws nothing for it: it dispatches `oli:aid` (bubbling from the root,
`detail = {kind, label}`, kind `talk` · `type` · `answer` · `null`) and the
host shows a test control outside the phone that calls `app.aid()`.

Several instances on one page work; each has its own theme, data, loop and bot.
The instance root is `.oli[data-theme="<id>"]`, also carrying
`data-scene` (`home` | `pop` | `stage`), `data-pop` (`thing` | `past`, while a
pop is open), `data-load`, `data-bot-state` (idle · listen · think · speak),
`data-bot-mood` (adds `attend` beside an opened thing and `wait` on a silent
stage), `data-dense` (present on a full day: more than six things on you; the
empty top is lower and later days fold to one line), `data-mic` (`on` only
while the microphone really listens), `data-motion` (`springs` | `legacy`) and
`data-daypart` (`sabah` · `gün` · `akşam` · `gece`), `data-quality`
(`q0`–`q3` · `2d`), `data-bg` (`engine` · `legacy` · `none`). Note: `data-load` is on
the root, so a host must scope its own `[data-load]` selectors.

## 2. Tokens

Set as inline custom properties on the instance root. Core clamps the ones
with a range and warns in the console when a value is outside it. Values
without a range are passed through as written.

| Token | Default (Düz) | Range / note |
|---|---|---|
| `ink` | `#111213` | base colour behind the canvas |
| `fg` `fg-2` `fg-3` `fg-4` | text, four steps | primary → faintest |
| `surface` `surface-2` `surface-3` | rows · pop card · menu part | |
| `line` `line-2` | hairlines | |
| `scrim` | `rgba(9,9,10,.4)` | over the home while a pop is open |
| `accent` | `#f3efe7` | focus ring, "now" on the rail |
| `tag-sand` `tag-peach` `tag-sage` `tag-butter` `tag-sky` `tag-lilac` | quiet tags | each thing gets one as `--o-c` |
| `font-ui` `font-display` `font-lyric` | families | no external fonts (no network) |
| `fs-micro` 11 · `fs-small` 13 · `fs-body` 15 · `fs-title` 17 · `fs-lead` 20 · `fs-display` 30 · `fs-lyric` 28 · `fs-lyric-old` 20 | px | each within ±15% of the base shown |
| `fw-body` `fw-strong` `fw-display` | weights | |
| `lh-body` `lh-tight` `track-display` | | |
| `u` | `4px` | 4–5 px; spacing is multiples of it |
| `gutter` | `20px` | 16–24 px |
| `r-thing` `r-work` `r-pop` `r-menu` `r-join` `r-ctl` | radii | `r-join` is the flat inner join of the menu (0–6) |
| `blur` | `16px` | 0–28 px, behind the opened thing |
| `depth-1` `depth-2` `depth-3` | box-shadow recipes | rows · pop · menu |
| `hl-h` | `.11em` | thickness of the meaning line |
| `d-quick` | 240ms | 180–360 |
| `d-pop` | 340ms | 260–420 |
| `d-stack` | 380ms | 280–480 |
| `d-travel` | 620ms | 500–800 (the bot) |
| `d-word` | 240ms | 160–320 |
| `d-think` | 1500ms | 1300–1800 |
| `e-move` `e-enter` `e-exit` `e-spring` | easings | any CSS easing |
| `bot-size` | `56px` | 44–64 px; the bot's nominal box |
| `stage-veil` | `rgba(10,10,11,.34)` | the dimming of the home under the stage (the stage also blurs it by `blur` × .6) |
| `grain` `grain-tint` | `.025` · `#fff` | 0–.06; core's static device-pixel grain over an engine background (§4a) |

`OLI.TOKEN_RANGES` lists the ranges at runtime.

## 3. CSS skins

`css` is a string. Core nests it under `.oli[data-theme="<id>"]`, so write
plain selectors (`.o-pop-card{…}`) and `&{…}` for the root. `@keyframes` are
hoisted out automatically; prefix their names with your id. Do not change
`display`, `position` or order of structural parts, and never hide something.

Stable class names:

| Part | Classes |
|---|---|
| Layers | `.o-bg` `.o-bg-canvas` `.o-bg-dom` · `.o-home` (scroller) `.o-flow` `.o-top` `.o-end` · `.o-ghosts` · `.o-scrim` · `.o-pop` · `.o-stage` · `.o-bot` `.o-bot-body` |
| Overview | `.o-overview` `.o-date` `.o-sentence` `.o-sub` |
| Shape line and rail | `.o-shape` (`.is-open`) `.o-shape-line` `.o-shape-entry` `.o-shape-time` `.o-shape-sep` `.o-shape-chev` · `.o-rail` `.o-rail-inner` `.o-rail-row` (`.is-now` `.is-free` `.is-fixed`) `.o-rail-time` `.o-rail-text` |
| Sections | `.o-section` `.o-today` `.o-coming` `.o-label` `.o-past-line` |
| Pinned work | `.o-pinned` (`.is-quiet` = no share today) `.o-pinned-head` `.o-pinned-title` `.o-pinned-meta` · `.o-band` `.o-band-cell` (`.is-done` `.is-today` `.is-later` `.is-full`) |
| A thing (row) | `.o-thing` + `.o-share` (today's share of a work) or `.o-small`; modifiers `.is-quiet` (no date, kept in today) `.is-waiting` `.is-soon` (deadline within three days) `.is-passed` `.is-due` `.is-later` `.is-lifted` (opened; invisible) `.is-holding` (the bot is about to land it) · `.o-thing-body` `.o-thing-main` `.o-thing-title` `.o-thing-meta` |
| Mark | `.o-mark` (the 44 px target) `.o-mark-dot` (uses `--o-c`) |
| Done form | `.o-done` (`.is-share` for a closed share) `.o-done-title` `.o-done-note` |
| Dropped form | `.o-dropped` (same parts; must look different from done) |
| Stack | `.o-stack` is the container and carries the plate (core: `background: var(--o-surface)`); `.o-stack-title` is transparent and is **not** a stacking context, while `.o-stack` isolates, so a skin's `::before/::after` with `z-index:-1` really sits behind. A plate meant to hang below must not overlap the container (translucent layers add up into a brighter band). The chevron turns on the `rotate` property (core sets it on the stack spring; do not animate `transform` on it). `.o-stack-rail` is gone. `.o-stack` + `.o-stack-group` `.o-stack-wait` `.o-stack-due` `.o-stack-day` `.o-stack-past`; states `.is-open` `.is-gathering`; `data-n` = 0–3 visible count; the colours inside: `data-colors="sand peach …"` and custom properties `--o-c` (first), `--o-c0`…`--o-c3`, `--o-cs` (a top-to-bottom gradient of them) · `.o-stack-title` `.o-stack-head` `.o-stack-name` `.o-stack-count` `.o-stack-hint` `.o-stack-chev` · `.o-stack-body` `.o-stack-inner` `.o-stack-shape` (a day's fixed entries) |
| Placed by the bot | `.is-placed` on a row for about four seconds after the bot placed it (core animates a glow in `--o-c`; `--o-glow-age` is the negative delay that keeps it continuous across re-renders) |
| Opened thing | `.o-pop-scroll` `.o-pop-card` (`.is-veiled` while it grows, `.is-short` when laid out short) `.o-pop-more` ("Ayrıntılar": opens the short card fully) `.o-pop-close` `.o-pop-kind` `.o-pop-title` · `.o-explain` `.o-explain-row` `.o-explain-label` `.o-explain-text` |
| Share bar | `.o-sharebar` `.o-sharebar-cell` (`.is-done` `.is-today` `.is-later`) `.o-sharebar-end` |
| Steps | `.o-steps` `.o-steps-label` `.o-steps-count` `.o-step` (`.is-done`) `.o-step-title` |
| Bot beside the thing | `.o-pop-talk` `.o-pop-botslot` `.o-pop-talk-body` |
| Bot speech line | `.o-say` (in the pop, on the stage as `.o-stage-say`, on the home as `.o-say.is-float` with `.is-on`) and its `.o-word` |
| Menu bubble | `.o-menu` (`data-level` 1–3) `.o-menu-head` (the chosen part, tap = back) `.o-menu-part` (`.is-chosen`, `:disabled` while acting) `.o-menu-or` ("ya da söyle") |
| Past pop | `.o-past-card` `.o-past-week` `.o-past-range` `.o-past-days` `.o-past-more` |
| Stage | `.o-stage[data-phase=listen\|speak\|wait\|type\|think\|ask\|heard\|off]` · `.o-listen-hint` · `.o-lyric` (`.is-shifted` `.is-dim` `.is-gone`) `.o-lyric-flow` `.o-lyric-line` (`.is-current`) `.o-word` `.o-block` (`.is-caught`; uses `--o-c`) `.o-caret` `.o-type-hint` · `.o-stage-hint` `.o-stage-ask` · `.o-heard` `.o-heard-row` `.o-heard-title` `.o-heard-where` · `.o-stage::before` (the veil over the home: the stage comes forward over it, never replaces it) · `.o-stage-past` (the scroller; most of the stage while waiting) `.o-ex-day` `.o-ex` `.o-ex-said` `.o-ex-line` · `.o-wait-tail` (last item of the scroller: the bot's slot and its line, so scrolling up pushes the bot down) `.o-wait-botslot` `.o-wait-text` `.o-wait-say` `.o-wait-hint` · `.o-stage-controls` `.o-ctl` (`.o-ctl-key` `.o-ctl-talk`; `.is-on` on the talk control only while the microphone listens; `.o-ctl-off` is the slash shown while it does not) |

## 4. Background

### 4a. The engine (default for a new theme)

Core owns one WebGL canvas per instance, the loop, the budget and the grain. A
theme gives a fragment function and a 2D fallback, nothing else:

```js
background: {
  fragment: `vec3 shade() { … }`,   // GLSL ES 1.0, returns the colour of this pixel
  paint2d(g, u) { … }              // optional: the same picture in Canvas 2D (no WebGL, or forced)
}
```

Core prepends a prelude: helpers `uv()` (0–1, **top-left origin**), `pos()`
(css px), `px()` (light-pass px), `hash`, `noise`, `fbm` (4 fixed octaves), and
the uniforms:

| Uniform | Meaning |
|---|---|
| `u_res` `u_css` `u_dpr` | light-pass px · css px · device ratio |
| `u_time` | seconds, already slowed: thinking eases it to ×0.08 over 600 ms, calm ×0.6, night ×0.8 |
| `u_scene` | weights home/pop/stage, smoothed 400 ms |
| `u_listen` `u_level` `u_think` | 0–1 (level: the voice, 30 Hz while the mic listens) |
| `u_scroll` `u_scrollV` | home scroll in screen heights, and its speed |
| `u_bot` `u_botV` `u_botGlow` | bot centre 0–1, velocity, the rig's glow |
| `u_pointer` | x, y (0–1), down |
| `u_day` `u_night` | 0–1 from midnight · 1 at night |
| `u_ink` `u_palette[6]` | rgb 0–1: ink and the six tags (sand, peach, sage, butter, sky, lilac) |
| `u_imp[8]` `u_impColor[8]` | impulses `(x, y css px, age s, kind)` and their colour; age > 3.9 = empty slot |
| `u_quality` `u_seed` `u_calm` | 0–1 · a per-mount seed · 1 after 20 s without input |

Impulse kinds (`OLI.IMP_KIND`): 1 done/share, 2 dropped, 3 a whole work, 4
land, 5 spread, 6 gather, 7 pop, 8 highlight, 9 held (the end of a placing).
They push into an 8-slot ring, oldest replaced, and expire at 4 s. The shader
decides what an impulse looks like. `paint2d(g, u)` gets the same state as
plain numbers (`u.imps`, `u.scene`, `u.listen`, `u.think`, `u.level`, …), with
`g` already scaled to css px on a half-resolution canvas.

**Grain** is core's, static, at 1 device px over the light: tokens `grain`
(0–.06, default .025) and `grain-tint`. Do not draw grain in the shader.

**Quality ladder** (root `data-quality`, `ctx.quality`): Q3 light pass at 0.75×
dpr (cap 2), Q2 0.5×, Q1 0.5× at 30 fps (the UI stays at 60; the bot's breath
also drops to 30 fps), Q0 a still frame redrawn on events only (the bot holds
a still pose). Start at Q2; step down when the median frame exceeds 18 ms, up
after 10 s under 12 ms, at most one step per 3 s; while a spring runs the
background drops one level. Reduced motion is Q0. Hidden or off-screen: paused.
The shell's "Işık" control forces a level or the 2D fallback (`app.setQuality`).

### 4b. Hooks (legacy, still supported)

```js
background: {
  create(layer, ctx) {      // layer = {canvas, dom, root}; full-bleed, behind everything
    return {
      resize(w, h, dpr) {},  // css px and device ratio; core already sized the canvas to w*dpr × h*dpr
      frame(t, dt, pointer, u) {}, // seconds, seconds since last frame, {x, y, down} in root px,
                                   // u = {scroll, scrollV, scrollMax, bot {x, y, vx, vy, mood}, botGlow,
                                   //      level, listen, think, day, night, calm, quality, scene, phase, w, h}
      event(type, data) {},     // see below
      destroy() {}
    };
  }
}
```

`layer.canvas` is a fresh canvas at every switch and core never takes a
context on it, so a hook theme may use WebGL or 2D on it (gap 8). With
reduced motion or at Q0, core calls `frame` once per event and on resize only.

### 4c. Events (both forms; `ctx.on(type, fn)` listens too)

All positions in root px; colours as the tag's token value.

| type | data |
|---|---|
| `scene` | `{from, to}` (`home` · `pop` · `stage`) |
| `settle` | `{x, y, el, color, kind}` at the contact moment (the mark's fill), kind `done` · `dropped` · `share` · `work`; `{x, y, kind: 'held'}` once when a placing tour ends; also `{x, y}` when a thing went into a gathered stack |
| `land` | `{x, y, el, color, last}` a thing the bot placed touched its slot |
| `spread` / `gather` | `{x, y, el, colors[]}`; gather fires when the body has folded |
| `pop` | `{open: true, x, y, rect, color}` / `{open: false}` |
| `stage` · `listening` · `thinking` | `{open}` · `{on}` · `{on}` |
| `level` | `{v}` 0–1, 30 Hz while the microphone listens |
| `word` | `{x, y, i, block}` a lyric word arrived |
| `highlight` | `{x, y, rect, color}` a block of meaning was caught |
| `scroll` | `{target: 'home' \| 'stage', y, max, h}` |
| `bot` | `{x, y, vx, vy, mood}` every frame while the bot moves, else on a change |
| `quality` | `{level}` |
| `resize` | `{w, h}` (only when not looping) |

The top third of the home is empty on purpose: the background lives there.

## 5. The bot

### 5a. Core's rig (default)

Core owns the bot: where it is, when it moves, and how it behaves. It draws one
creature with **fixed eyes** (two short rounded strokes, nothing else on the
face) in five designs. A theme picks the default design; the owner may choose
**form and colour** (prototype: the shell's "Bot" control, `app.setBot({design,
color})`); eyes, motion and personality stay. `app.bot` → `{design, color, mood}`.

```js
bot: {
  params: { design: 'fener', color: 'butter', size: 54 },   // all optional
  skin: { create(host, ctx) { return { draw(ch, t) {}, destroy() {} }; } }  // optional: draw on top / instead
}
```

| Design | Form | Material · light | Eyes (spacing · height · slant · length) | Colour · size |
|---|---|---|---|---|
| `cakil` Çakıl | `pebble` superellipse, aspect 1.14, round 2.6 | matte · top | .34 · .52 · 4° · .13 | sand · 56 |
| `damla` Damla | `drop`, tip upward that trails the motion | soft · rim | .26 · .56 · 2° · .13 | sky · 52 |
| `fener` Fener | `lantern`, rounded square, round 3.4 | glow · inner | .24 · .42 · 0° · .14 | butter · 54 |
| `bulut` Bulut | `puff`, three lobes breathing out of phase | soft · top, fuzzy edge | .36 · .50 · 8° · .12 | lilac · 58 |
| `kor` Kor | `ember`, a near-circle with no hard edge, afterglow in travel | glow · inner | .28 · .50 · 3° · .10, open ×.8 | peach · 46 |

`OLI.BOT_DESIGNS` lists them. The design's size sets `--o-bot-size` (44–64).

**Channels**, computed every frame (written as custom properties on the host
for a CSS skin, and passed to `skin.draw(ch, t)`): `--b-open` (eye openness,
blink included), `--b-gaze-x` `--b-gaze-y` (−1…1), `--b-tilt` (deg),
`--b-lean` (deg), `--b-sx` `--b-sy` (gesture squash), `--b-bob` (px),
`--b-glow` (0–1), `--b-level` (voice 0–1). The SVG has stable classes
`.o-rig` `.o-rig-body` `.o-rig-shape` `.o-rig-eyes` `.o-rig-glow`
`.o-rig-shadow`; the host carries `data-bot-form` and `data-bot-design`.

**Three layers**, composed by core: mood (`idle` `attend` `listen` `wait`
`think` `speak` `sleep` `offline`; root `data-bot-mood`), locomotion (lean
into the velocity, stretch along the speed, `character.lean` and `.squash`;
gaze leads toward the destination before it leaves; the path bows by
`character.arc`), gestures (`nod`, `settle`, `wake`, `notice`, blended over the
mood). Blinks every 3–7 s, one double blink in seven; breath and drift are
value noise, never a sine. Listening opens the eyes and the glow with the
voice level; speaking narrows them a little on each of its own words. 60 s
without a touch on the home: `sleep`; a touch wakes it. Reduced motion: a
still pose per mood, no breath. Not yet: `offline` has no trigger in the sketch.

### 5b. A theme's own bot (legacy)

If `bot.create` exists, it wins and core's rig is not drawn:

```js
bot: {
  create(host, ctx) {   // host = a box of --o-bot-size, positioned and scaled by core
    return { set(state, info) {}, destroy() {} };
  }
}
```

Core owns where the bot is and when it moves; the theme owns how it looks at
any scale (core scales the host from about 0.6 to 1). States:

- persistent: `idle`, `listen`, `think`, `speak` (core's moods `attend` and
  `wait` reach `set()` as `idle`; read `data-bot-mood` on the root for them);
- `travel` with `info = {from, to}` (rects in root px) at the start of a move;
- one-shots that must not change the persistent look for long: `settle`
  (end of a move), `nod` (understood, placed). After a one-shot return to the
  last persistent state yourself; core also re-sends it after a travel.

## 6. Motion

### 6a. The spring runtime (default)

Everything that moves in space or size runs on spring channels: each value
keeps its velocity, and a new target mid-motion simply retargets it. A spread
called during a gather reverses without stopping; a tap is never dropped
because a motion is running. A theme tunes it with numbers, not code:

```js
motion: {
  springs: { settle: {duration: .40, bounce: .12}, travel: {duration: .7, bounce: .2} },
  character: { lean: .4, squash: .3, arc: .4, wordBlur: 1, stagger: .5 }   // 0–1; stagger scales the 28 ms step
}
```

| Spring | Used by | Default (s, bounce) | Range |
|---|---|---|---|
| `press` | every tappable on pointer-down (scale ≈ .97 on the `scale` property) | .18, 0 | .14–.24, 0–.1 |
| `quick` | fades, the menu parts, small one-shots | .24, 0 | .18–.36, 0–.15 |
| `settle` | row → done/dropped form (height, the mark's fill) | .36, .08 | .26–.48, 0–.2 |
| `pop` / `popClose` | the card grows from its row / shrinks back | .38, .06 / .30, 0 | .26–.48 / .24–.40 |
| `stack` | spread/gather body and children; the FLIP of rows that move | .42, .04 | .28–.52, 0–.12 |
| `travel` | the bot | .62, .12 | .50–.80, 0–.3 |
| `land` | a thing leaving the bot for its slot | .40, .15 | .30–.52, 0–.25 |
| `menu` | the menu's height | .30, 0 | .24–.40, 0–.1 |
| `scene`, `scroll`, `carry` | reserved for the next steps | .48 / .70 / .20 | |

Without `springs`, the `d-*` tokens scale the springs they belong to (a theme
with `d-stack: 456ms` gets a stack spring 1.2× longer). `e-*` easings remain
for words and fades.

`ctx` for motion code (also usable inside hooks):
- `ctx.to(el, props, spring, {from, vel, delay, clear, contact})` → a promise
  `{done: true}` at rest or `{done: false}` when retargeted; never rejects.
  `props` are channels: `x y` (px), `sx sy` (scale), `o` (opacity), `h`
  (height px), `clip` (visible height of a card), `ps` (press scale), `st`
  (scrollTop). The promise has `.at(p)`: resolves when the motion reaches
  progress `p` (a cue). `contact` is called at the first crossing of the target.
- `ctx.set(el, props)`, `ctx.clear(el)`, `ctx.moving(el)`, `ctx.val(el, p)`.
- `ctx.seq()` → `{after, cue, stagger, alive}`: steps of a sequence that the
  user has interrupted never start. `ctx.stagger(i)` → ms for the i-th item.
- `ctx.signal`: an `AbortSignal`, aborted when the user's intent changes.
- `ctx.contact(el)`: a hook announces the moment its weight touches; core
  then fires the background event (`settle`, `land`, `gather`). If a hook
  never calls it, core fires at the hook's end.
- `ctx.time` `{hour, part, night}`, `ctx.quality` (0–3, §4a), `ctx.character`,
  `ctx.on(type, fn)` (the event bus, §4c; returns an unsubscribe function).
- Reduced motion: positions jump, opacity cross-fades (~.2 s); same order of
  events, same contact moments.

### 6b. Hooks (override, legacy path)

A theme that defines any hook function is on the **legacy path**: its hooks
run as before, and every hook it does not define, plus `ctx.defaults`, is the
legacy WAAPI version (`OLI.legacy`). The four round-2 themes are on this path.
A new theme should tune springs instead. When a hook is used:

Each hook gets real elements and rects (`{x, y, w, h}` in root px, not
screen px) and must return a promise that resolves when its motion ends, so
core can sequence. `this` is `ctx`; `ctx` is also passed as the last argument.
Defaults live in `OLI.defaults` / `ctx.defaults`; call one to extend it:
`return ctx.defaults.pop.call(this, el, from, open)`.

| Hook | Called when | Contract |
|---|---|---|
| `settle(el, from)` | a row became its done or dropped form | `el` is the new form, `from` the old row's rect; animate height from `from.h` |
| `unsettle(el, from)` | "Geri aç" brought a row back | reverse of settle |
| `pop(el, from, open)` | the opened card grows / shrinks | `el` = `.o-pop-card` at its final layout; `from` = the thing's rect or `null`; when closing, end invisible (`fill: forwards`) |
| `spread(stackEl, children)` | a stack or the rail opens | core already added `.is-open`; the title is `[data-title]`, the body `[data-body]`; grow the body from its current height, bring children out of the title. May be called mid-gather: start from the current look |
| `gather(stackEl, children)` | a stack or the rail closes | core added `.is-gathering`; children travel into the title, the body folds to 0; end state held (`fill: forwards`); core removes `.is-open` and cleans inline styles after |
| `land(el, from)` | a new thing or an understood row arrives | `from` = the bot's rect |
| `word(el)` | one word of the lyric or a bot line appears | |
| `highlight(blockEl)` | a whole block of meaning is caught | default adds `.is-caught` (a continuous underline); one line under the whole block, never per word |
| `menuStep(menuEl, dir, prevH)` | the menu shows / goes deeper / goes back | `dir` = `in` · `forward` · `back`; animate height from `prevH` |
| `travel(el, from, to, o)` | the bot moves (`o.kind = 'bot'`) or a thing goes into a closed stack (`o.kind = 'thing'`; legacy themes also get `o.fade = true`; the spring default shrinks it into the title instead of fading) | `el` is absolutely placed at 0,0 with `transform-origin: 0 0`; leave `el.style.transform` at `to` |
| `sceneChange(from, to, layers)` | home or pop ↔ stage | `layers = {root, home, pop, scrim, stage}`; core sets `data-scene` first, so animate from the old look to the CSS end state |

`ctx`: `root`, `reduced` (prefers-reduced-motion; cross-fades only, same
order), `dur(name)` → ms within range, `ease(name)`, `rel(el)` → rect in root
px, `scale()` (the root may be CSS-scaled), `size()`, `scene`, `defaults`.

Every hook must be interruptible: a second tap may call the opposite hook
while yours runs. Read the current transform/opacity first (the defaults do),
cancel your own animations, then animate from there.

## 7. Words

The copy is fixed by the structure. A theme may only retune three
atmospheric strings; other keys are ignored:

- `listening` — the calm hint while the stage listens (default "dinliyorum");
- `typeHint` — the faint placeholder in the lyric when typing (default "yaz…");
- `botLabel` — the bot's accessible name (default "Asistan").

## 8. Rules of thumb

- Feeling first: write in the theme file's header which feeling it serves.
- Only `--o-*` tokens and the classes above; no IDs, no structure.
- No network: no web fonts or images from outside; draw in code.
- No red, no exclamation marks, no praise, no confetti.
- Check with `node shoot.js --theme` after dropping your file in `.shots/theme-test.js`, or build and switch in the picker.

## 10. Core pass 5: marks, areas, the new structures

**Registration** gains `marks: {render(slot, state, {area}) → markup}`.
`slot` is the area's colour slot (`lilac` Okul, `butter` Resmi işler, `rose`
Ev, `sky` İş, `sand` Kendim, `apricot` Sosyal; `OLI.AREAS`), `state` is one of
`open` `done` `undated` `dropped` `share` (today's share closed). Core puts the
markup in `.o-mark-dot.is-drawn[data-state]`; without `marks`, core draws its
ring. Tokens gain `tag-apricot` and `tag-rose`.

**Background** gains a two-pass form: `background: {passes: {light,
composite, tile: {data, n}, lightRes, fps, uniforms(st, u)}, paint2d}`. Both
shaders are full GLSL (with `main`); core sets `uRes`, `uOrig`, `uSpan` (390 ×
the screen's height in those units), binds `uL` (pass 1's output) and
`uTile`, and calls `uniforms(st, u)` → `{light: {...}, composite: {...}}`
each frame, where `st = {time, listen, think, scene, settle: [x, y, age]}`.
Pass 1 renders at `lightRes` (css scale), pass 2 at device pixels; `fps` caps
the background's rate. Token `grain: 0` turns core's grain off (the skin's
material is in its composite).

**Stable classes**:

| Part | Classes |
|---|---|
| Area and leaf | `.o-area` (in the detail line) · `.o-due` (`.is-small`) `.o-due-hr` `.o-leaf` (`b` weekday, `span` day) |
| Group header | `.o-stack-title` · `.o-stack-sign` (`data-n`) `.o-pile-0` (front) `.o-pile-1` (up-right) `.o-pile-2` (back-left) · `.o-stack-name` · `.o-stack-count`. No chevron, no hint. |
| Pieces | `.o-pc` + `.is-sq` · `.is-half` · `.is-full` on the thing's own element (CSS `order` sets the band order) |
| Work | `.o-pinned.o-work` (`.is-open`) · `.o-work-back` · `.o-work-head` `.o-work-title` · `.o-work-days` `.o-wd` (`.is-done` `.is-today` `.is-later`; `--h` hours, `--hh` share of the largest) · `.o-work-labels` (`u` per day) · token `--o-work-today` |
| Deadline strip | `.o-dl` (`.is-empty`) `.o-dl-label` `.o-dl-view` `.o-dl-track` `.o-dl-card` (`.o-dl-top` `.o-dl-name` `.o-dl-area`) `.o-dl-more` `.o-dl-none` |
| Overview | `.oli[data-pop=due]` · `.o-due-card` `.o-due-days` `.o-due-day` `.o-due-dayhead` `.o-due-dayname` `.o-due-left` `.o-due-row` `.o-due-rowt` `.o-due-rowh` |
| Bot | rig design `kil` (`form: 'clay'`, bead eyes) |

**Morphs.** A theme must not set `width`/`height` inline-sensitive rules on
`.o-pc`, `.o-wd`, `.o-work-back` with `!important`: core animates their size
from the old form to the new. Spring channel `w` (width) joins `h`.

**Animation rule** (also in SPEC "One animation language"): the same element
moves; one family of springs; containers and children move together; coming
forward = the home stays, blurred, and the thing grows out of what was touched;
everything interruptible.

Test seams (probes only): `app._add(group, titles)`, `app._open(key, on)`,
`app._emit(type, data)`.

## 11. Core pass 6a/6b: the day line, own children, skin options

**Day line** classes: `.o-day` (`.is-open`, `role=button`, `aria-expanded`) with absolutely placed text
pieces core moves with springs: `.o-day-tx` (with `em` for an hour, `em.is-end`), `.o-day-nm` (name),
`.o-day-dt` (length, "sonrası boş"), `.o-day-fr` (a free gap), `.o-day-sep` (the middle dot, the "+k"
fold). A theme colours and sizes them; it must not set `transform`, `opacity` or `height` on them or on
`.o-day` (core owns those). `.o-day` clips sideways (`overflow-x: clip`). No beads, segments or moon any
more.

**`data-own`.** An element with `data-own` keeps its children through a render: core patches its
attributes only. For runtime-built parts (the day line).

**Skin options** (prototype). `app.setSkinOption(k, v)` stores `{k: v}`; the background's
`uniforms(st, u)` reads them as `u.skin`. Kil: `zemin` `kil` (default, flat clay with a trace more tooth
where the light falls) · `kum` (deniz kumu) · `kadife`; `warm` 0–1 moves the light toward a warmer
apricot, never toward plum. The tool strip has "Zemin" and "Işık sıcaklığı".

**Header y** (prototype): `app.setHeaderY(k)` sets `--o-top-k` (default .23).

**Canvas rule** (6b): core assigns the background canvas's width and height only when they change
(assigning clears a canvas even to the same value) and draws in the same frame after a real change.
Quality no longer drops a step while anything moves.

**Bot one-shots** (6b, from sketches/bot, on the existing rig, no new character): `nod` (two soft dips,
eyes down), `settled` (a breath in, then it sinks and its eyes soften; fired when a thing, a share or a
whole work closes), `wake` (rises, two blinks, a small shake), `settle` (the landing after a travel, a
grounded squash) and a short crouch when a travel starts. Squash is grounded at the bottom of the body.
Test seam (probes only): `app._bot(state)`.

## 12. Core pass 7: what the build holds, and two runtime rules

**Build**: core, Düz (`theme-base.js`, the plain reference) and Kil. The unmaintained skins (Sakin, Sıcak,
Minimal, the old Kil) live in `themes/old/`, out of the build and the picker. The legacy contract (a theme
with its own motion hooks runs on `OLI.defaults`; a theme may bring `background.create` or `bot.create`)
stays, and shoot.js still tests it with a throwaway theme.

**Layout changes are measured before anything moves**: core measures every keyed element's new rect first
(a size morph at its natural new size, everything else with the morphs held at their current size), then
shifts. A theme hook must not read layout in between. `.o-work-days` joins the size morphs.

**A staggered motion still waiting for its start** (`ctx.to(..., {delay})`) is not resolved by the end of
an earlier motion on the same element.

## 13. Core pass 8: pops (design A), marks, the bot's eye

**Pop A classes**: `.o-pop-scroll.o-pop-a` · `.o-pop-card` (`.has-body`, `.is-landing` while it has the row's
depth: at the start of opening and during closing) · `.o-pop-head` (the row's own markup, `data-act="pop-close"`)
· `.o-pop-bd` (`.o-work-days` band, `.o-pop-bandl` with `.is-today`) · `.o-pop-talk` `.o-pop-botslot`
`.o-say` (`.o-say-f` facts, `.o-say-ask` request) `.o-menu` `.o-menu-or`. `.oli[data-bot-behind]` while the bot
travels into or out of a pop (it sits under the pop's layer). The pop hook for a `.o-pop-a` card closes on the
`pop` spring without fading; a theme that replaces `pop` must keep that. Clips use the element's own corner.

**Marks**: `undated` is the same filled shape at the same size as `open`, quieter (Kil: `.kil-mk-q`).

**Bot**: the eye's openness is fixed (moods are posture and blink); sleep closes it fully. No mood or one-shot
changes the eye's shape.

## 14. Core pass 9: corners, plates, the day bar

**Spring channels** gain `rt` / `rb` (top / bottom corner radius, px) and `pl` (a group's back plates, 0
tucked … 1 out, written as `--o-pl`). Render morphs corners of any keyed shape whose radius changes; the pop
hook morphs the card from the touched thing's corners. A skin draws the plates from `--o-pl` (Kil: shadow
offsets and the margin below a closed group).

**Day bar** classes: `.o-dl-box` (the plate around strip and bar) · `.o-dl-bar` · `.o-dl-win` (the window;
core writes its transform and width) · `.o-dl-day` (`.has` with `--o-c`, `.in` inside the window, `i` the dot).

**Pops**: `.o-pop-rev` marks the overview and the past (reverse on the pop spring, fade in the last part).
No pop has `.o-pop-close` any more.

## 15. Core pass 10: the pop driver, stage, bot state, Gren, stamp

**Pop motion is core's** (one shared-element driver); a theme's `pop` hook is no longer called. Classes while a
pop flies: `.o-pop-fx` `.o-pop-plate` (`i.is-dest`, `i.is-src` skins) `.o-pop-clone` (the source's content) and
`.o-pop-card.is-flying` (transparent; a theme must not give it a ground or shadow with more specificity than
core's `!important`).

**Stage** (`sceneChange` on the spring runtime): the stage's opacity goes from where it is; `scene` spring.

**Bot**: `data-bot-behind` is core-owned and derived from the scene. Mood owners as in SPEC.

**Gren**: `app.setGrain(on)` sets `.oli[data-grain]` and `--o-grain-tile` (128 px, made once); the scrim and the
stage veil carry it. **Build stamp**: build.py writes `<!-- @stamp -->` in shell.html (hash · time).
Test seams: `app._deadlines(n, span)`.

## 9. Sound and haptics

Core synthesises five material sounds with WebAudio (no files) and fires them
at contact moments; everything else is silent. Audio starts only after the
first gesture on the page; the shell has "Ses" and "Titreşim" toggles
(`OLI.sound.setOn`, `OLI.sound.setHaptics`).

| Moment (event) | Sound | Peak | Haptic (iOS mapping) |
|---|---|---|---|
| Bitti on a small thing or a share (`settle` done/share) | `tick`: band-passed noise 8 ms + 170 Hz body | −32 dBFS | transient .55 / sharpness .25 |
| A whole work ends (`settle` work) | `whole`: the tick, then a soft fifth 220 + 330 Hz | −34 | two transients .55, then .3 after 90 ms |
| Bırak (`settle` dropped) | `drop` ("nefes"): pink noise swept 900 → 320 Hz, no pitch | −36 | transient .3 / .1 |
| Listening opens (tap on the bot) | `listen` ("kulak"): 520 → 660 Hz glide + soft noise, before the mic opens | −36 | transient .45 / .4 |
| Held (`settle` held, the tour's end) | `held`: 392 → 294 Hz falling fourth, sine + triangle | −32 | transient .6 |
| A thing lands (`land`), a stack opens/closes | — | | transient .25 / `.selection` |
| "Bugün değil" and other moves | — | | `.selection` |

Rules: never while the microphone listens (`data-mic="on"`: dropped, not
delayed); one sound at a time (a new one ducks the old by 9 dB); the same
sound at most once per 250 ms; ±3 % pitch and ±1.5 dB per play; late night
(23–05) −6 dB and "held" becomes a tick. Haptics are data (`OLI.HAPTICS`) and
use `navigator.vibrate` where it exists; on device they map to
`UIImpactFeedbackGenerator` / `CHHapticPattern` transients with the
intensity and sharpness above, `.selection` to `UISelectionFeedbackGenerator`.

A theme may retune the timbre, never the moments or the level:

```js
sound: { body: 1.0, bright: 1.0, air: 1.0, decay: 1.0, held: [1, .75] }
// body .7–1.3 · bright .7–1.4 · air .5–1.5 · decay .8–1.4 · held: each note .6–1.0 of 392 Hz
```

`OLI.sound.log` records every play (with `played` and a `reason`: muted,
speech, locked, repeat) and every haptic; `OLI.sound.render(name)` renders a
sound offline. `app._emit(type, data)` is a test seam for probes.
