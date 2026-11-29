# Core pass 6, part A — the day line, the highlight switch, the sheet's fixes

Feeling served: relief; one glance tells the day; nothing snaps.
Sheet: `.shots/core_pass6a.jpg`. Probes: `.shots/core6/` (interrupt.js, daymid.js,
reduced.js, wide.js), `.shots/core5/` (heights.js, hl.js, work.js).

## What I made

1. **First screen.** The header sits at one fixed y for every load (top room 14 %
   of the screen; shoot checks light = full, 149.2 px). Strip cards are 100 px
   (leaf, time and area in one top row, name up to two lines below). Dense-day
   spacing tightened (end space, coming titles, today's stack titles, section gaps,
   shares). A full day's first screen now holds header, day line, strip, the work
   with its share and two more rows (Sonuç bölümünü yaz, Burs formu), with the
   lit sky above the date still open. **Full home: 1.52 screens** (was 1.87).
2. **Day line** (material3 design A, "Boncuktan sarkma"). Closed it is the
   sentence line as before; a tap swings the same elements around the now bead
   into the vertical day: hours, timed things with length, free gaps said plainly
   ("2 sa boş", "1 sa boş", "sonrası boş"). One spring drives `t`; a second tap
   retargets it keeping velocity, so it reverses from wherever it is. No chevron.
   A full day whose sentence does not fit folds later things into "+k" (no dots).
   First version swung on a plain angle lerp: the depth arrived in the first
   third and shoved the strip down at 44 px/frame. Now the depth grows evenly and
   the angle follows from it (still a circle around the bead); the host's height
   is its elements' real extent, so nothing below is ever overlapped. Max step now
   16.8 px/frame through open→close→open. `.o-day` clips sideways
   (`overflow-x: clip`) — the open form's hidden length labels widened the flow.
3. **Highlight.** A stays default. B (Zemin ve uzak çubuk) and E (Uzak çubuk) are
   `&[data-hl=b|e]` rules in Kil over its token set (`--kil-hl-ground`, `--kil-p`),
   values from material3. Bars keep a `.3em` gap under the descenders; the caught
   words stay the brightest thing. App API `setHighlight(v)` / `highlight`; shell
   strip button "Vurgu A/B/E" cycles them (outside the phone).
4. **No chevrons.** The pop's "Ayrıntılar" glyph is gone (opens by morph on tap).
   shoot.js has a new `noChevrons` check over the home, a pop and the overview:
   chevron elements, `::before/::after` glyphs and text glyphs. All three pass.
5. **Overview close: not built.** The overview's rows are not the strip's elements
   (a different structure, a calendar list by day), so a "travel back" would be a
   ghost choreography, not the same element moving. It still fades back over the
   strip as before.
6. **Work open form.** Labels under the columns are 13.5 (fs-small) at fg-2, the
   numbers fg. After opening, if the work's bottom (including the growth still to
   come, read from the morph's target) would sit within 168 px of the home's
   bottom fade, the home is carried up on the travel spring (`st` channel), never
   past the work's own top. Wheel, touch or pointerdown on the home drops the
   carry at once. Probe: gap to bottom 168–195 px, both loads.
7. **Interrupt probe** (`.shots/core6/interrupt.js`, extends core1's): day line
   open→close→open continuous and ×7 rapid settles open at rest, then closes at
   rest; work open→close→open continuous (6.4 px/frame), opened work clear of the
   fade, wheel during carry takes the scroll back; strip drag released then card
   tap → pop open, strip at rest; overview open/close ×4 → home, pop hidden;
   highlight cycled during a catch → no errors. All 20 checks ok.

## Verified in frames

- build.py; shoot.js on Kil: all checks pass, no console or page errors (after the
  `overflow-x: clip` fix; the first run failed "flow wider than screen" at 390).
- 360 and 430 all-open layout clean; laptop 1440×900 no horizontal scroll, controls
  outside the phone.
- Day line mid-motion frames (open and close) at 70–450 ms: no overlap with
  "Teslimler".
- Highlight A/B/E captured at the same moment of the same sentence.
- Reduced motion: day line and work carry jump to their end; no errors.
- Sakin, Sıcak, Minimal still load and show the day line.

## Not verified

- Real device feel of the swing and the carry (headless frames only, 60 Hz rAF).
- Highlight interrupt check only proves nothing breaks; it does not judge the look
  mid-switch.
- Sound of spread/gather on the day line (emitted, not listened to).

## Shared contracts changed

- SPEC.md: "Core pass 6a" section (header y, day line, carry, strip cards,
  overview close). Chevron rule extended to pops and the overview.
- THEME_API.md §11: day line classes and what core owns on them; `data-own`
  (an element whose children survive render); `app.setHighlight` / `data-hl`
  variants and the letters rule.
- core.js: `patchKids` skips children of `data-own` elements.
- Shell notes (Turkish) rewritten for 6a, with one question for Eren.

## Weakest part

The day line mid-swing: for ~100 ms the texts pass close to each other near the
bead (the "1… Ş…" frame) before they spread. It is continuous and never
overlaps the strip, but it is the least calm moment of the pass. Second: the
share pop's week graph labels crowd at 360 (pre-existing, outside this brief).
