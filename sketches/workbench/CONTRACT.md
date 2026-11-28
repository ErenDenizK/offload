# Workbench contract

The workbench is one published page (the "Offload Sketch" artifact) that
presents design prototypes for Eren to try, compare and answer questions
about. It is a sketchbook for interaction logic. Visual language is
deliberately absent: neutral greys, system font, a white circle for the bot.

## Files

```
sketches/workbench/
  CONTRACT.md      this file
  shell.html       page shell: layout, panels, version log, answers (kit agent)
  kit.css          shared tokens, item forms, bot, stage, motion (kit agent)
  kit.js           shared helpers, exposes window.OL (kit agent)
  data.js          shared fake data, exposes OL.data (kit agent)
  protos/<id>.js   one file per prototype (prototype agents)
  logic.tr.html    Turkish rendering of docs/product_logic.md, a fragment (kit agent)
  log/<n>-a|b.jpg  thumbnails for the version log, n = version 1, 2, 3 (kit agent; `node shoot.js --thumbs`)
  build.py         inlines everything into dist/index.html (kit agent)
  dist/index.html  the published file, generated, committed
  shoot.js         renders dist/index.html with Playwright for review
```

`build.py` includes `protos/*.js` sorted by name with `flow.js` last. The
side list follows that order and the first prototype is selected on first
open, so new prototypes come before the ported flow. A prototype file must
not contain the text `</script` (the build stops if it does).

Everything is inlined at build time. The published page loads no external
files or CDNs. The Artifact tool wraps the file in its own
`<!doctype>…<body>`, so `dist/index.html` starts with `<title>` and the
`<meta name="claude:viewport-fit-sides" content="cover">` tag, then `<style>`,
markup and `<script>`. No `<html>`, `<head>` or `<body>` tags. Page title is
exactly `Offload Sketch 01` (keep it stable).

**`wb-*` is reserved for the shell.** Every shell class starts with `wb-`
(`.wb-rail`, `.wb-toolbar`, `.wb-topbar`, `.wb-frame`, `.wb-tile`, `.wb-pin-b`,
`.wb-panel` …), so shell styles never reach into a prototype and the other way
round. Never use a `wb-` class in a prototype. Prototype classes stay under
`.p-<id>`; kit classes (`.it`, `.row`, `.sheet`, `.floatbar` …) are shared. The shell's data
hooks (`data-act`, `data-go`, `data-load`, `data-pop` …) are only read outside
`.device`, so a prototype may use any data attribute inside its root.

## A prototype module

```js
OL.proto({
  id: 'grouping',                 // matches the file name
  kind: 'board',                  // optional: show the variants as component tiles on a board (see below)
  title: 'Gruplama',              // Turkish, short
  question: '…',                  // the one question this prototype answers (Turkish)
  note: '…',                      // lead's overall note, HTML allowed (Turkish)
  ask: [{id:'grouping-1', q:'…'}],// questions for Eren; he types answers in the side panel
  css: `…`,                       // every selector starts with .p-<id>
  variants: [{
    id: 'a', name: 'Gün rayı',    // short Turkish name
    bet: '…',                     // what this variant bets on
    plus: ['…'], minus: ['…'],    // honest strengths and weaknesses
    pins: { key: {t:'…', b:'…', d:'…'} },  // notes on objects: title, body, doubt (optional)
    mount(root, ctx) { … }        // build the variant inside root; return { reset() }
  }]
});
```

- `root` is an empty `div.device.p-<id>` sized like a phone (390 wide and
  640–844 tall on wide screens; on a phone it is the full screen below the
  shell's top bar, e.g. 390×680). It is `position:relative; overflow:hidden`
  and already in the document when `mount` runs, so you can measure it. The
  size can change later (window resize): use a `ResizeObserver` on `root` if
  something depends on it. Fill it; never touch anything outside.
- On wide screens the shell shows each variant's `plus` and `minus` under its
  device (two lines each, joined with a dot, then "devamı" to the side panel):
  keep each item one short sentence, strongest first.
- **Board prototypes (`kind: 'board'`).** Not every question needs the whole
  app around it. A board shows each variant as a component tile, not in a
  phone frame: a responsive grid (tiles at least 340px wide, as many columns as
  fit; one column on a phone, where the tabs scroll to a tile). Each tile is a
  caption (letter + name), the live component, and directly under it the
  variant's `bet` and its `plus` / `minus` list. The board scrolls vertically.
  `mount(root, ctx)` gets `root` = `div.device.tile-body.p-<id>`: the tile's
  full width (about 340–420px, it changes with the window: use a
  `ResizeObserver`), **height by your content** (min-height 200px), kit base
  styles apply (it is also a `.device`), `position:relative; overflow:hidden`.
  `ctx.board === true`. Pins, notes mode, asks, reset and the load switch work
  the same. A board variant must still render acceptably if it is mounted in a
  phone frame (fixed height, `ctx.board` false): do not depend on the tile's
  auto height for anything but its own size. If a tile opens `OL.sheet`, give
  the tile enough min-height for the pop-up.
- `ctx.load` is `'light'` or `'packed'`. `ctx.onLoad(fn)` is called when Eren
  switches; re-render on it.
- Mark any element that has a note with `data-pin="key"`. The shell draws the
  numbered badges and outlines in an overlay above the device (it never
  changes your DOM, so re-rendering is fine) and shows the note in the side
  panel or in a small box beside the object. If several elements share a
  key, only the first visible one in document order gets the badge. Elements
  that are scrolled out, hidden or covered by something else in the device
  get no badge. Numbers run across all variants in `pins` order. In notes
  mode the shell swallows click, pointer, touch and key events inside the
  device, so prototypes need no special handling.
- `ask` ids are stored as `answers/<id>` in the artifact's database: use only
  letters, digits, `-` and `_`, prefixed with the prototype id (`touch-1`).
  The shell adds one free box per prototype with id `<id>-free`.
- A variant must work alone and several times on one page (three variants
  are shown side by side on wide screens). Query inside `root` only. No ids.
- Keep each variant small: one question, the moments needed to answer it.
  Scripted fake flows are fine and expected. No dead controls: if something
  is shown, it does something, or it is not shown.

## Kit API (`window.OL`)

```
OL.proto(def)                      register a prototype (its css is injected once)
OL.protos                          registered prototypes, in build order
OL.data.items(load)                fresh array of fake things for 'light' | 'packed'
OL.data.shape(day, load='packed')  fixed schedule (shape, P1) for a day offset, sorted by h:
                                   [{h:'09:00', end:'10:50', t:'Calculus I', c:'sky'}]
                                   Weekly classes Mon–Fri (offsets 2–6) in both loads. Only in 'packed':
                                   today 17:00 Grup toplantısı + 17:00 Spor (a clash), Çar 15:30 Diş hekimi,
                                   Per 16:00 Proje sunumu. Offsets 0, 1 and 9 have no classes.
                                   Shape entries are not things: never ticked, never in items().
OL.data.dump()                     the five things created by the scripted brain-dump
OL.data.WHEN                       {id: 'when' text} for the dumped things, used by stage.heard
OL.data.SCRIPT_DUMP, SCRIPT_DONE   scripted speech: array of lines; a line is [[text, color?], …]
OL.DAY[offset], OL.SHORT[offset]   Turkish day names; today is Cumartesi 28 Kasım, offset 0; DAY[9] = 'Sonra'
OL.num(n), OL.cap(s)               Turkish number word (0–39), capitalize
OL.wait(ms)                        promise
OL.esc(s)                          HTML-escape text you put into templates
OL.rel(root, el)                   {x, y, w, h} of el relative to root
OL.reduced                         true when the viewer prefers reduced motion
OL.tag(item, extraClass?)          HTML for the kind+color mark  <i class="tag k-…" style="--c:…">
OL.mark(item)                      HTML for the complete target: <button class="mark" data-done="id"> with the tag inside (44px hit area)
OL.doneLine(item, fresh?)          HTML for a finished thing: <button class="done-line" data-id data-undo="id">; fresh = play the settle animation once
OL.sheet(root, html, {from, onClose})   the opened thing: a pop-up card (`.sheet`) that grows out of `from` (the element
                                   that opened it; without it, out of the centre) to a centred card inside root (max-height 78%,
                                   scrolls inside). The home behind dims and blurs lightly (`.sheet-scrim`). Tapping outside or
                                   the card's × reverses the motion back into `from`. Returns {el, close()}; close() is async.
                                   el is a direct child of root; you may rewrite el.innerHTML (the × is kept). Not a drawer:
                                   nothing slides up from the bottom anywhere.
OL.bot(root)                       creates the bot inside root; returns
   { el, pos, to(x, y, scale), toEl(el, {side, gap, scale}), home(anchorEl, scale=.8),
     state('idle'|'listen'|'think'), nod(), say(text, {at, above, avoid, ms}), hush(), bubble }
   to/toEl/home return a promise that resolves when the travel is done (650 ms); the first home() does not travel.
   toEl side: 'right' (default, centred on el's right edge), 'left', 'after' (just past el's right edge, gap px
   between, default 8: use it beside short text so the last word stays readable), 'before' (mirrored). gap also
   nudges 'right'/'left' outward. Always clamped 24px inside root.
   say at:'bot' (default) = a line beside the bot, first line level with it, on the side with more room.
   at:'bottom' = a bubble beside the bot when the bot sits low (its home), else at the bottom right.
   above: el = the line sits above el (a bottom bar, a tray). avoid: el = the line must not cover el (moves above
   it, or below when there is no room). After toEl(el) the next say avoids el by itself; pass avoid:null to stop that.
   ms = hide after ms (otherwise it stays until hush()). say returns the bubble element.
OL.stage(root, bot, opts)          the dictation stage; opts.top = y of the first line (default 96); returns
   { el, open(), speak(script), think(ms), heard(items, whenText, line), close() }   all async
   open: the bot travels to the top left (x 49, level with the first line) and listens.
   speak: lyric lines, newest bright and large, older smaller and faded; the words of a caught span sit in one
   `span.mks` and get one continuous colored underline (drawn left to right, unbroken across words and line
   wraps) a beat after the line ends, and the bot nods. Reuse `.mks` (+ `.mk` to draw) in your own transcripts.
   think(ms): clamped to 1.3–1.8 s, the bot thinks, the words dim.
   heard: words leave, the bot says `line` beside itself, then the items appear as equal-width rows
   (mark, title, when-text right aligned). whenText is a function(item) or an {id: text} map
   (default OL.data.WHEN, falls back to item.m). heard([], null, line) = only the sentence.
   close: the stage fades out; move the bot home yourself.
OL.tour(root, bot, scroller, ids, act, opts?)   for each [data-id=id] inside root: scroll the scroller so it sits
   comfortably in view, move the bot beside it, call act(el), nod. Scrolls back to the top at the end. async
   opts: {top, bottom} = the visible band in px from the scroller's edges (default 120 / 130; with a band the thing
   is centred in it), reveal(id) = async hook run before each visit (open a collapsed day or group so the thing
   exists), side / gap / scale = how the bot stands (see toEl), back:false = stay where the tour ended.
OL.toast(root, text, {at:'top'|'bottom', bottom}?)   a short quiet line, 2.8 s; default 96px above the bottom
```

Kit CSS details: `.it` is the base of every thing form (`.it .t` title,
`.it .m` meta, `.it .body` the tappable area next to the mark). Forms:
`.row` (thin, for a clock time; `.row.shape` dashed and without a mark for
the fixed schedule, `.row.part` dotted for a share of split work, `.clash`
adds the quiet butter edge), `.card` (with `.plan` bar), `.pills` grid of
`.pill`, `.done-line`. Motion states: `.it.settling` (being completed),
`.going` (leaving), `.arriving` (invisible until the bot lands it),
`.landed` (spring in), `.lit` (the opened thing). Sheet parts: `.sh-head`,
`.sh-meta`, `.sh-desc`, `.sh-subs` with `.sh-sub(.on)`, `.acts` row of
buttons (`.quiet` for the secondary one); they work inside `.sheet` or inside
any neutral `.steps` container. `.over` (date line, sentence, sub line with
room between them and generous top space; set `--oh` for its min-height),
`.lab`, `.pad` (18px side padding with safe areas), `.bot-home`.
`.pills` columns are `minmax(0,1fr)` and a pill's title ends in an ellipsis.
Tag kinds are scoped: `.tag.k-now` etc. only style `.tag` elements.

**Floating controls.** Bottom controls float over the content; there is no
bar and no band behind them. Put `.floatbar` on the bottom control row
(absolute at the bottom, transparent, `pointer-events` only on its children,
safe-area aware) and `.floatfade` on the scroller underneath: the content
fades out under the controls and the fade lifts as you reach the end of the
scroll. Keep ~120px bottom padding in the scroller. Buttons inside `.device`
are reset with zero specificity, so any class you set wins. The device is a
size container (`container-type:inline-size`), so `@container` works.

A thing (every field is always present, empty ones are `null`, `''`, `[]`, `0`):
`{id, t (title), k (kind: now|loose|due|fixed|block), c (color name),
due (day offset or null), plan (day offset or null), win (text or ''),
h (clock or ''), m (meta text), desc, subs:[{t, done}], parts:[[day, hours]],
doneHours, area ('Okul'|'Ev'|'Alışveriş'|'Kişisel'), done, dropped}`.
In the data, `p17` Dönem projesi has `due:6, plan:0` and parts on days 0–4
(P2: its deadline is Friday, today holds 3 of its hours); `p13` and `p16`
have only a due day; `p19`, `p20` and `n3` have no day at all ("whenever");
`n4` has a window ('2 gün içinde'); `n5` is a dumped appointment (`k:'fixed'`,
`h:'16:00'`): treat it like shape (no mark).

Colors: `sand peach sage butter sky lilac` (CSS vars `--sand` …).
Kit classes prototypes may reuse: `.tag .k-*`, `.mark` (the complete target),
`.row` (thin row), `.card`, `.pill`, `.done-line`, `.lab`, `.over` (overview
block with `.date`, `h1`, `.sub`), `.sheet` (opened-thing pop-up), `.steps`,
`.floatbar`, `.floatfade`, `.mks`.

## Design rules every prototype follows

Read `docs/product_logic.md` (principles P1–P9) and
`docs/design_brief.md` sections 1–4 first.

- **Feeling first.** Arrive tense, leave lighter. Calm, clear, bounded.
- **Touch grammar (P4).** Tap opens. The left mark completes. Hold talks about
  that thing. Never make one tap mean two things.
- **Cause (P7).** Nothing appears, disappears, opens or reorders without a
  visible cause: the finger, or the bot visibly doing it. No abrupt cuts;
  every change is animated from where it was to where it goes.
- **Motion.** Use the kit easings (`--ease`, `--spring`). Frequent actions
  200–350 ms. Bot travel 600–700 ms. Realistic waiting: "thinking" takes
  1.3–1.8 s and is shown calmly. Respect `prefers-reduced-motion`.
- **Copy.** Turkish, informal "sen", short. No praise, no exclamation marks,
  no guilt, no red. A late thing is stated plainly ("Pazar geçti").
- **No visual language.** Neutral greys from the kit tokens, system font,
  pastel tags only as quiet marks. Do not add gradients, glass, serif type,
  shadows for style, icons libraries or emoji. (The pop-up's light blur is a
  behaviour cue, the one allowed exception.)
- **No drawers.** Opened things and panels grow out of the object that opened
  them (`OL.sheet` with `from`) and shrink back into it.
- **Honest notes.** `plus`/`minus`/pins say what really works and what does
  not. Doubts are welcome.

## Checking

`python3 sketches/workbench/build.py && node sketches/workbench/shoot.js`
renders the page at phone size (390×780) and wide (1440×900) into
`sketches/workbench/.shots/` (git-ignored). With `OL_DIST=<dir>` the build
writes `<dir>/index.html` and shoot.js reads it and writes frames into the
parent of `<dir>`; `OL_SHOTS=<dir>` sets the frame folder directly. Look at
the frames yourself before reporting. No console errors.

`shoot.js` always selects `flow` and runs the scripted checks on it
(dump, understood rows, tour, spoken done, tap opens the pop-up, tap outside
closes it, mark completes, reset, load switch, notes pop-up, decision desk).
For your own prototype run `node sketches/workbench/shoot.js --proto <id>`:
it writes `<id>-phone-*.png` (every variant via the tabs; on a board the tabs
scroll to each tile), `<id>-phone-panel.png` and `<id>-wide-*.png`, default
and notes mode, and prints console errors. Script extra moments with
Playwright the same way if you need them (wrap dist/index.html inside
`<body>`). Stable hooks: `[data-nav] [data-go="proto:<id>"]` on wide, the
`[data-picker]` menu then `[data-menu] [data-go="proto:<id>"]` on a phone,
`[data-tabs] [data-vi="<n>"]`, `[data-load="light|packed"]` and
`[data-act="reset|notes|pins|panel"]` inside `.wb-toolbar` (wide) or
`.wb-topbar` (phone); devices are `.wb-frame > .device`, board tiles
`.wb-tile .tile-body`.
