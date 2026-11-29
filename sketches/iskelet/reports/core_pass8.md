# Core pass 8: pop design A, plus message 27

Feeling served: relief. The thing comes to you, says itself once, and lets you put it down.
Sheet: `.shots/core_pass8.jpg`. Probes: `.shots/core6/` (popa.js, popclose.js, interrupt.js, wclosed.js, stackm.js, marks.js).

## Built

**Pop A replaces the thing pops in every case**: a simple thing, a deadline (from a row or from the strip), today's share of a work, a waiting thing, and the sub-menus ("Bir gün seç", "Daha az yaptım…", "Bütün iş…").

- **The head** is the row's own markup with its keys removed: same mark, title, detail line and place. The card has the row's ground; only its depth grows, so the row lifts forward about 4 px while the home blurs.
- **A share** carries the work's band under the head, plus one line: "6 saati bitti · bugün · Cuma 17:00 teslim".
- **The sentence** comes from `talkOf()`, which says each fact once: what the row, leaf or band already show is not repeated. Facts are dim; the request is strong, on its own line.
- **The choices** are 48 px parts, then "ya da söyle", all on the x 60 text line beside the mark axis at 38.
- **Outcomes** show on the row: Bitti gives a tick, a quiet title and "bitti"; Bırak gives a dash and "bıraktın".

**The study's weak points:**
1. **A simple thing barely grows.** The opening is now the row lifting (depth and a 4 px rise), the blur, the bot arriving and the choices unfolding on the spring. There is no fake growth.
2. **The bot crossed the choices.** It now travels under the pop's layer (`data-bot-behind`), over the blurred home, and comes forward at its slot. Waiting for it to pass made the first tappable choice 842 ms late; going under keeps it at 255 ms.
3. **The 8.5 px leaf label.** The leaf is the only third type size inside a pop (8.5 px, 7.5 px on the small leaf); everything else is 16 / 13.5.
4. **✕.** It is gone from thing pops. You close by tapping the blurred home or the thing; Escape also closes. The overview and the past keep their ✕ (not in this brief).

**Message 27:**
1. **Close as the exact reverse.** It runs on the same `pop` spring with no fade, and the card hands over to its row at rest. A close called mid-opening used to aim at "row + current translation". It now aims at the row; checked at 140 ms and at rest, the card lands within 0 px at full opacity. Clips now use the element's own corner, 18 px for a row card.
2. **Waiting marks.** The same filled Rafine shape at the same size, quieter (colour drawn toward the plate, softer light, a small shadow), never an outline. Checked at 1× and 2×.
3. **Work.** Closed, it is one low plate: the backing is 59 px, down from 77, with the title over a short progress line and the leaf beside both. Open, the graph spans the width and the share's top corners go from 18 px to 8 px, back on close.
4. **Groups.** The back plates take part in the motion: they slide up under the front plate as the body grows and come back out as soon as a close starts. It is one interpolated shadow list on the stack duration (a CSS transition, not an FX spring), with no fade or swap.
5. **Bot eye.** Openness is fixed in every mood and one-shot; only the blink and sleep (fully closed) close it. The voice and "settle breath" no longer narrow it.
6. **Week strip** above "Önümüzde": removed (code, CSS, docs). The day groups stay as before.

## Verified

- shoot.js on Kil passes everything, with no console errors. The first tappable choice arrives at 255 ms, and the pop opens unscrolled with every choice on screen and no close well at 360, 390 and 430.
- Interrupt probe: all 26 checks pass. New ones: close at 140 ms and at rest returns into the row with no fade; a sub-menu forward and back during opening; pop open/close ×5 in 400 ms ends clean.
- Reduced motion is clean.

## Not verified / not built

- Real-device feel of the lift on a simple thing (see the question in the notes).
- The overview and past pops still use the old form.

## Shared contracts changed

- SPEC: a new "Pops: design A" section; work, group and waiting-mark lines; the week strip removed.
- THEME_API §13: pop A classes, the bot-behind state, the no-fade close for A cards, the clip corner, the waiting mark and the fixed eye.
- core.js:
  - removed `kindLine`, `explainRows`, `sharebarHTML`, `updateBar`, `fitPop`, `popMore`, `botLineFor`, the week strip and 22 dead CSS rules;
  - the pop hook subtracts the running translation;
  - the clip uses the element's own radius.

## Technical state (delta)

- **Sound:** every pop motion is reversible from any point and covered by the probe.
- **Sound:** about 300 lines of old pop code are gone.
- **Fragile:** the head is the row's own markup with its keys stripped by a regex. A future row attribute that must not appear in a pop has to be stripped too.
- **Fragile:** the group plates' motion is a CSS transition matched to the stack duration, not a spring, so a fast reversal can drift from the body's spring by a few px.
- **Risky:** the bot passing under semi-transparent choices shows faintly through them during their fade-in.

## Weakest part

A short thing's pop. Its card does not grow, and it reads as opening only through the lift and the choices unfolding. Whether that feels like "opening" is the question in the shell notes.
