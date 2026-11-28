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
  log/*.jpg        thumbnails for the version log (kit agent)
  build.py         inlines everything into dist/index.html (kit agent)
  dist/index.html  the published file, generated, committed
  shoot.js         renders dist/index.html with Playwright for review
```

Everything is inlined at build time. The published page loads no external
files or CDNs. The Artifact tool wraps the file in its own
`<!doctype>…<body>`, so `dist/index.html` starts with `<title>` and the
`<meta name="claude:viewport-fit-sides" content="cover">` tag, then `<style>`,
markup and `<script>`. No `<html>`, `<head>` or `<body>` tags. Page title is
exactly `Offload Sketch 01` (keep it stable).

## A prototype module

```js
OL.proto({
  id: 'grouping',                 // matches the file name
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

- `root` is an empty `div.device.p-<id>` sized like a phone (about 390×780,
  can be 360–430 wide, 640–880 tall). Fill it; never touch anything outside.
- `ctx.load` is `'light'` or `'packed'`. `ctx.onLoad(fn)` is called when Eren
  switches; re-render on it.
- Mark any element that has a note with `data-pin="key"`. The shell draws the
  numbered badges and shows the note in the side panel. In notes mode the
  shell swallows clicks, so prototypes need no special handling.
- A variant must work alone and several times on one page (three variants
  are shown side by side on wide screens). Query inside `root` only. No ids.
- Keep each variant small: one question, the moments needed to answer it.
  Scripted fake flows are fine and expected. No dead controls: if something
  is shown, it does something, or it is not shown.

## Kit API (`window.OL`)

```
OL.proto(def)                      register a prototype
OL.data.items(load)                fresh array of fake things for 'light' | 'packed'
OL.data.shape(day)                 fixed schedule entries for a day offset: [{h:'09:00', end:'10:50', t:'Calculus', c:'sky'}]
OL.data.dump()                     the five things created by the scripted brain-dump
OL.data.SCRIPT_DUMP, SCRIPT_DONE   scripted speech: array of lines; a line is [[text, color?], …]
OL.DAY[offset], OL.SHORT[offset]   Turkish day names; today is Cumartesi 28 Kasım, offset 0
OL.num(n), OL.cap(s)               Turkish number word, capitalize
OL.wait(ms)                        promise
OL.tag(item)                       HTML for the kind+color mark  <i class="tag k-…">
OL.bot(root)                       creates the bot inside root; returns
   { el, to(x, y, scale), toEl(el, {side:'right'|'left', scale}), home(el), state('idle'|'listen'|'think'), nod(),
     say(text, {at:'bot'|'bottom', ms}) , hush() }
OL.stage(root, bot, opts)          the dictation stage; returns
   { open(), speak(script), think(ms), heard(items, whenText), close() }   all async
   The bot sits at the top left, level with the first line. Caught spans light up inside the sentence.
OL.tour(root, bot, scroller, ids, act)   scroll to each [data-id], move the bot there, call act(el); async
OL.toast(root, text)
```

A thing: `{id, t (title), k (kind: now|loose|due|fixed|block), c (color name),
due (day offset or null), plan (day offset or null), win (text or ''),
h (clock or ''), m (meta text), desc, subs:[{t, done}], parts:[[day, hours]],
doneHours, area ('Okul'|'Ev'|'Alışveriş'|'Kişisel'), done, dropped}`.

Colors: `sand peach sage butter sky lilac` (CSS vars `--sand` …).
Kit classes prototypes may reuse: `.tag .k-*`, `.mark` (the complete target),
`.row` (thin row), `.card`, `.pill`, `.done-line`, `.lab`, `.over` (overview
block with `.date`, `h1`, `.sub`), `.sheet` (opened-thing surface).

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
  shadows for style, icons libraries or emoji.
- **Honest notes.** `plus`/`minus`/pins say what really works and what does
  not. Doubts are welcome.

## Checking

`python3 sketches/workbench/build.py && node sketches/workbench/shoot.js`
renders the page at phone size (390×780) and wide (1440×900) into
`sketches/workbench/.shots/` (git-ignored). Look at the frames yourself
before reporting. No console errors.
