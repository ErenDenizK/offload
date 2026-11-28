# Visual language directions — shared brief

Four makers each build ONE complete visual language for Offload as a live
study. A fifth builds the page that shows them side by side. This file is the
shared contract.

## What Offload is (the only source of the visual language)

You speak what is in your head; the app turns it into a calm, clear picture
and holds it. Promise: "Söyle, unut, ben tutuyorum." Metaphor: a shelf you can
lean on. The user arrives tense and leaves lighter; the core emotion is
relief (ferahlık). The brand is a calm hand: warm, competent, rarely and
lightly playful. Never a coach, never a cheerleader: no praise, no confetti,
no red, no guilt. The emotional arc of every session: tension → release (you
speak, words flow) → order (things settle) → relief. Relief in sensory terms:
the space opens up, motion slows, sound gets lower and sparser. Rewards are
physical (settling, weight, release). Read `docs/design_brief.md` in full.

**No reference is a starting point.** Do not borrow the palette, type or
layout of any existing app. Each direction grows from the feelings above
through its own material idea. Dark mode only. Everything procedural (CSS,
SVG filters, canvas): no image files, no external requests, no web fonts
from a CDN (use system font stacks chosen with care, e.g. `ui-rounded`,
`ui-serif`, `"New York"`, `"SF Pro Rounded"`, `"Avenir Next"`, `Georgia`,
with fallbacks; say which face you intend for the real iOS app).

## The four directions (one maker each; stay inside yours, make it extreme)

| id | Name | Material idea | Motion personality | Bot |
|---|---|---|---|---|
| `kece` | Keçe | A shelf in lamp light. Warm near-black browns, felt and paper fibre, a soft pool of warm light from above. Things have weight and rest on surfaces. | Gravity: things drop a little, settle, stop. Short, damped, heavy. | A smooth pebble that sits ON things; it leans, it rests. |
| `su` | Su | Relief as still water. Deep green-black, slow caustic light, soft refraction. Things float and come to rest like leaves. | Fluid: long eases, drift, ripples spreading from a touch. | A droplet that stretches when it moves and rounds when it rests. |
| `murekkep` | Mürekkep | Ink on dark paper. Almost monochrome, warm paper grain, one ink accent. Things are written, not placed. | Drawn: strokes appear, ink spreads and dries, lines underline themselves. | An ink blot with two eyes that changes shape; leaves a faint trail that dries. |
| `kil` | Kil | Soft clay on a dark table. Matte pastel objects with soft shading, thumb-pressed edges. Warm and touchable. | Squash and stretch: springy but calm, things press in and puff back. | A small clay blob; squishes when it lands, tilts its head. |

Each direction decides for itself: palette (a dark base, 4–6 quiet tag
colors, text colors meeting WCAG AA), texture, light, typography (display +
text, tested with Turkish ğ ş ç ö ü ı İ), corner and edge language, how depth
is shown, motion timings and easings, and the bot's form, face and states.
Name, in words, the sound character and haptic character you intend (they
cannot be heard here).

## What every direction must show (same content, so they compare fairly)

A phone-sized scene (root is about 390×780) with three scenes, switched by
`setScene(name)`. All copy Turkish, informal, short.

**1. `ev` — home.** The top third stays empty of text (Eren: "never start
with text at the very top; the empty space becomes meaningful with the
background"). Then: date line "Cumartesi, 28 Kasım"; sentence "Bugün beş şey
sende."; sub line "Yedi şey daha bende."; a compact "shape of the day" line
("17:00 Grup toplantısı · 19:00 Coffs"); then things in one flow:
- a work card: "Fizik lab raporu", "bu gece 23:59", 2 steps;
- a spread-work share: "Literatür özeti" with small "Dönem projesi · bugün 3 saat";
- a smart stack, like collapsed notifications: "Ev · 3" (Duş, Masayı topla,
  Çamaşır) that expands in place on tap;
- a small thing: "Market".
The bot rests at the bottom right, floating (no bar). Interactions: tap a
thing's left mark → it completes with this direction's settle (physical
reward) and becomes a quiet done form, tap again to undo; tap the stack →
expands/collapses; idle ambient life in background and bot.

**2. `sahne` — the dictation stage.** Full screen, airy. The bot is at the
top left, level with the first line. Words appear one by one, large, lyric
style (newest line brightest, older lines recede); caught phrases get this
direction's highlight as one continuous mark. Script (loop on entering the
scene, replay on tap): "Ya şimdi, [algoritma ödevi pazara kadar,]
unutmayayım." / "Akşam [Coffs'ta çalışırım] herhalde." / "Ha bir de [sticker
alacaktım] kaç haftadır." Then the bot thinks calmly for about 1.5 s
(beautiful waiting), then says: "Tamam, üçü de bende." Show listen, think and
speak states of the bot.

**3. `soru` — a thing opened with the bot's question.** The home behind is
blurred/dimmed in this direction's way; "Dönem projesi" has popped open from
its place (title, "Cuma teslim · 6/20 saat", a five-day share bar, three
steps); the bot sits beside it and asks "Bugünkü payı ne yapalım?" with a
choice menu that is ONE bubble split into parts — outer corners round, inner
joins flat or barely rounded: "Bitti" / "1 saat yaptım" / "Bugün değil".
Tapping "Bugün değil" opens the next step in the same menu language:
"Yarına" / "Bir gün seç" / "Sonra". Tapping an end choice plays this
direction's confirmation and returns to the first question. A small quiet
line under the menu: "ya da söyle".

## Module contract

One file per direction: `sketches/directions/<id>.js`:

```js
window.OLD = window.OLD || { list: [] };
OLD.list.push({
  id: 'kece', name: 'Keçe',
  idea: '…',            // one Turkish sentence: the material idea
  words: { color:'…', type:'…', motion:'…', sound:'…', haptic:'…', bot:'…' }, // short Turkish phrases
  plus: ['…'], minus: ['…'],   // honest, 2–3 each, Turkish
  css: `…`,             // every selector starts with .d-<id>
  mount(root) {         // root: empty div.d-<id>, position:relative, overflow:hidden, ~390×780
    …
    return { setScene(name) {/* 'ev' | 'sahne' | 'soru' */}, destroy() {} };
  }
});
```

- Work only inside `root`; no ids; must run with all four mounted at once.
- Pause animation loops when the root is not visible (IntersectionObserver)
  and respect `prefers-reduced-motion` (a still, beautiful state).
- Canvas/shader work must stay smooth: target 60 fps on a laptop with four
  directions on screen; prefer CSS/SVG where it is enough; cap canvas DPR at 2.
- The file must not contain the text `</script`.

## Checking

Makers test with their own small harness under
`sketches/directions/.shots/<id>/` (git-ignored): wrap the module in a page,
mount at 390×780, screenshot each scene and mid-interaction with Playwright
(`require('playwright')`, `chromium.launch()`), READ the PNGs and refine.
Judge like a designer: is it beautiful, is it calm, is it clearly different
from the other three, does it feel like relief? Zero console errors.
