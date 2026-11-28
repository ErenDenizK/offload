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
  background: { create(layer, ctx) { … } },   // §4, optional
  bot: { create(host, ctx) { … } },           // §5, optional (core draws a plain circle)
  motion: { settle(el, from) { … }, … },      // §6, optional, any subset
  words: { listening, typeHint, botLabel }    // §7, optional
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
app.destroy();                  // stops the loop, removes listeners and the DOM
app.state;                      // {scene, phase, busy, turn, bot} for tests
```

Several instances on one page work; each has its own theme, data, loop and bot.
The instance root is `.oli[data-theme="<id>"]`, also carrying
`data-scene` (`home` | `pop` | `stage`), `data-pop` (`thing` | `past`, while a
pop is open), `data-load` and `data-bot-state`.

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
| Stack | `.o-stack` + `.o-stack-group` `.o-stack-wait` `.o-stack-due` `.o-stack-day` `.o-stack-past`; states `.is-open` `.is-gathering`; `data-n` = 0–3 visible count · `.o-stack-title` `.o-stack-head` `.o-stack-name` `.o-stack-count` `.o-stack-hint` `.o-stack-chev` · `.o-stack-body` `.o-stack-inner` `.o-stack-shape` (a day's fixed entries) |
| Opened thing | `.o-pop-scroll` `.o-pop-card` (`.is-veiled` while it grows) `.o-pop-close` `.o-pop-kind` `.o-pop-title` · `.o-explain` `.o-explain-row` `.o-explain-label` `.o-explain-text` |
| Share bar | `.o-sharebar` `.o-sharebar-cell` (`.is-done` `.is-today` `.is-later`) `.o-sharebar-end` |
| Steps | `.o-steps` `.o-steps-label` `.o-steps-count` `.o-step` (`.is-done`) `.o-step-title` |
| Bot beside the thing | `.o-pop-talk` `.o-pop-botslot` `.o-pop-talk-body` |
| Bot speech line | `.o-say` (in the pop, on the stage as `.o-stage-say`, on the home as `.o-say.is-float` with `.is-on`) and its `.o-word` |
| Menu bubble | `.o-menu` (`data-level` 1–3) `.o-menu-head` (the chosen part, tap = back) `.o-menu-part` (`.is-chosen`, `:disabled` while acting) `.o-menu-or` ("ya da söyle") |
| Past pop | `.o-past-card` `.o-past-week` `.o-past-range` `.o-past-days` `.o-past-more` |
| Stage | `.o-stage[data-phase=listen\|speak\|wait\|type\|think\|ask\|heard\|off]` · `.o-listen-hint` · `.o-lyric` (`.is-shifted` `.is-dim` `.is-gone`) `.o-lyric-flow` `.o-lyric-line` (`.is-current`) `.o-word` `.o-block` (`.is-caught`; uses `--o-c`) `.o-caret` `.o-type-hint` · `.o-stage-hint` `.o-stage-ask` · `.o-heard` `.o-heard-row` `.o-heard-title` `.o-heard-where` · `.o-stage-past` `.o-ex-day` `.o-ex` `.o-ex-said` `.o-ex-line` · `.o-stage-controls` `.o-ctl` (`.o-ctl-key` `.o-ctl-talk`, `.is-on`) · `.o-proto-aid` (prototype only) |

## 4. Background hook

```js
background: {
  create(layer, ctx) {      // layer = {canvas, dom, root}; full-bleed, behind everything
    return {
      resize(w, h, dpr) {},  // css px and device ratio; core already sized the canvas to w*dpr × h*dpr
      frame(t, dt, pointer) {}, // seconds, seconds since last frame, {x, y, down} in root px
      event(type, data) {},     // see below
      destroy() {}
    };
  }
}
```

Core calls `frame` every animation frame while the instance is visible and the
page is shown. It pauses when hidden or off-screen. With reduced motion, core
calls `frame` once per event and on resize only, never in a loop; draw a still
picture then. Events (`data` in root px):

| type | data |
|---|---|
| `scene` | `{from, to}` (`home` · `pop` · `stage`) |
| `settle` | `{x, y}` a thing closed, landed or went into a stack |
| `spread` / `gather` | `{x, y}` a stack (or the rail) opened / closed |
| `pop` | `{open: true, x, y}` / `{open: false}` |
| `stage` | `{open}` |
| `listening` | `{on}` |
| `thinking` | `{on}` |
| `resize` | `{w, h}` (only when not looping) |

The top third of the home is empty on purpose: the background lives there.

## 5. Bot hook

```js
bot: {
  create(host, ctx) {   // host = a box of --o-bot-size, positioned and scaled by core
    return { set(state, info) {}, destroy() {} };
  }
}
```

Core owns where the bot is and when it moves; the theme owns how it looks at
any scale (core scales the host from about 0.6 to 1). States:

- persistent: `idle`, `listen`, `think`, `speak`;
- `travel` with `info = {from, to}` (rects in root px) at the start of a move;
- one-shots that must not change the persistent look for long: `settle`
  (end of a move), `nod` (understood, placed). After a one-shot return to the
  last persistent state yourself; core also re-sends it after a travel.

## 6. Motion hooks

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
| `travel(el, from, to, o)` | the bot moves (`o.kind = 'bot'`) or a thing goes into a closed stack (`o.kind = 'thing'`, `o.fade = true`) | `el` is absolutely placed at 0,0 with `transform-origin: 0 0`; leave `el.style.transform` at `to` |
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
