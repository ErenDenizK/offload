# Core pass 9: pop from the open work, corners, the Sıra day bar, header

Feeling served: relief. What you touch is what comes to you, and the week sits under the deadlines in one glance.
Sheet: `.shots/core_pass9.jpg`. Probes in `.shots/core6/`:
- `radius.js` (new): corners and clip per frame
- `popwork.js`, `strip9.js`, `interrupt.js`, `g9.js`, `reduced.js`

## Built

1. **Pop from an open work.** The head is the touched share, in the shape it has at that moment: its squared top corners (8 px) under the open work. I chose **detach**. The share lifts, and its corners morph to the card's 26 px on the pop spring while the work stays in place. On close it comes back and re-attaches the same way (26 → 8). Lifting work and share together would make the touched thing larger than what was touched. The sentence and the choices now travel with the card on its spring; before, a card that rose to fit left its sentence waiting above it.
2. **Corners everywhere.**
   - New spring channels `rt` and `rb` (top and bottom radius). Render morphs the corners of any keyed shape whose radius changes, such as the work's backing and the share under an open work. That share used a CSS transition before; it now runs on the spring.
   - The pop hook morphs from the touched thing's corners: row 18, strip card 16, square piece 12, attached share 8. The card ends at 18 (row) or 26 (with a body).
   - A clip always uses the element's corners in that frame.
   - Radius scale: 5 (joined menu parts), 8 (attached), 12 (pieces), 16 (strip cards), 18 (rows, plates), 22 (menu ends), 26 (pop cards, the strip plate).
   - Probe (`radius.js`), 11 open/close cases: 0 snaps, and the clip matched the corner in every frame. Cases: the share under the open work, the work's backing, a strip card, a square piece, the overview.
   - **Bug found:** the overview used to return into the *past line*. It read the pop kind after the attribute was already deleted. It now returns into the strip plate.
3. **The Sıra day bar** (deadlines2, prototype 5), as in his image.
   - The strip and the bar share one plate.
   - The bar shows nine days (Bgn, Paz, Pzt …) with a dot in the deadline's colour under each day that has one.
   - ONE window encloses the days covered by the two visible cards. It is drawn from the strip's spring position every frame, so it slides and resizes on the same spring, mid-drag included.
   - A day with a deadline is a button that slides the strip to it; a day without one is not a control.
4. **Header:** the default is now 29 %, between 23 % and the old 35 %. The stepper steps 23 / 29 / 35.
5. **Leftovers.**
   - The overview and past pops have no ✕. A tap outside closes them, and they return on the pop spring into what they came from, fading only in the last 30 %.
   - The group back plates run on a spring channel (`pl` → `--o-pl`), no longer a CSS transition. The margin below a closed group rides the same channel.
   - The QA2 rapid-reversal minor is not done.
6. **Bot eye (correction):** already consistent. No mood holds a squint: the eye is open except for blinks and sleep. No other bot work.

## Verified

- shoot.js on Kil: everything passes, with no console errors. First tappable choice at 262 ms; full home 1.76 screens with the header at 29 %. 360/430 layouts clean; the laptop frame has no horizontal scroll.
- Interrupt probe: all 26 checks pass, including:
  - pop close at 140 ms and at rest returns into the row with no fade;
  - pop ×5 in 400 ms;
  - a sub-menu step during opening;
  - the work + pop bug;
  - groups of 9/12 reversed ×40 (0 half states).
- Radius probe: 11 of 11 cases, 0 snaps, the clip matches the corner in every frame.
- Reduced motion is clean; Düz still loads.

## Not verified / not built

- The QA2 rapid group reversal: pieces still cross for about 0.3 s.
- No iPhone check.

## Shared contracts changed

- **SPEC:** header 29 %; the day bar; the head from an attached share; corners; overview and past without ✕.
- **THEME_API §14:** `rt`/`rb`/`pl` channels, the day bar classes, `.o-pop-rev`.
- **core.css / kil.js:** removed `.o-pop-close` and its styles.

## Technical state (delta)

- **Sound:** every corner change is now a spring channel, and a probe checks it per frame.
- **Sound:** pop sources are read before state changes; this fixed the overview going to the wrong place.
- **Fragile:** the window's days come from the cards' order. A card without a deadline day would count as today; none exists now.
- **Fragile:** render reads every keyed element's corner radius on each render (one `getComputedStyle` each). It is fine on taps, but it costs more when lists grow.
- **Risky:** the plate channel can be cleared by a FLIP motion ending on the same group mid-way. It would show as a small jump, and I have not seen it.

## Weakest part

The day bar window is driven from the cards' order. When two visible cards share a day, or the "Hepsi" end card is in view, the window only states "these days". It is honest, but it is my reading of the prototype, so it needs his eye (the question is in the notes).

The menu bubble now keeps its corners while it unfolds (`border-radius` on the clipping container). Before, its bottom corner was cut flat for about 150 ms.
