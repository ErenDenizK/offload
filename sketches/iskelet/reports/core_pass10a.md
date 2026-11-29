# Core pass 10 (A and B): pops as one shared element, the day bar slider, bot state

Feeling served: relief. What you touch comes to you and goes back to where it is now; nothing cuts, nothing sticks.
Sheet: `.shots/core_pass10a.jpg`. Probes in `.shots/core6/`:
- `shared.js` (new): frame 0 = the source, last frame = the source, scrim tied to travel, no leftovers
- `bar10.js` (day bar with 0/1/5/8 deadlines)
- `interrupt.js` (+3 stage and bot checks), `radius.js`, `prof.js` and `longt.js` (long tasks), `reduced.js`

## Root causes and their mechanisms

**QA3 A. The head was not the touched element.**
- One driver now runs every pop: a single progress p on the pop spring (`popDrive`).
- A plate carries rect, corners and ground from the source (measured at the tap) to the card. Inside it, the source's own content (a key-less clone) fades out while the card's fades in.
- A work's pinned card or strip card opens with the work as the head.

**QA3 B. Colour mismatch.**
- The plate has two skins. The source skin carries the source's computed ground and shadow and fades into the card's computed ones.
- No head colour is fixed anywhere; probe: ground equals the source's at frame 0 for 7/7 source types.

**QA3 C. The scrim was gone before the card was home.**
- The scrim's opacity (the blur), the sentence and the choices take their value from the same p, both ways and through interruptions.
- Probe: on close, 0 frames where the scrim is below 0.2 while the card is more than 30 % from home.

**QA3 D/E/F/G. The small ones.**
- **Clip:** the card is clipped to the plate, so the head text is never cut past the shape's own corners.
- **Outcome close:** the outcome is applied before the close. The source is read at its target form (running translations and sizes taken at their targets), so after Bitti the card lands on the done row: Δ 0.00 px, was 18.
- **Replaced pop:** a pop replaced by a new tap stops and fades where it is.
- **Bot layer:** in reduced motion it is derived, so nothing is left behind.

**Bot/stage A. The stage cut when reversed.**
- `sceneChange` runs on the spring runtime from the stage's current opacity: from the running value when it is moving, from the previous end state when at rest.
- Probe: stage ×6 at 110 ms is continuous.

**Bot/stage B. `data-bot-behind` was stuck.**
- The layer is derived in one function from the scene: under the pop's layer only while a pop is open or closing and the bot is not at its slot.
- Every bot update and scene step calls it; no handler sets or clears it.

**Bot/stage C/5. Moods collapsed to idle after a travel.**
- `botTo` now restores the real mood, not its legacy name.
- Every mood other than idle and sleep has an owner (pop or stage). A 1 s check ends a mood whose owner is gone, so a mood can neither vanish early nor stick.

**Bot/stage D. Sleep came from false quiet.**
- Activity is any input: pointer, wheel, home scroll, key, voice level. An open pop or stage, a tour, a hidden page or a live mic keep it awake.
- Sleep needs 5 min of quiet (was 60 s without a pointerdown). Any input wakes it at once.
- Awake, the eye is never part-closed. Eye openness is constant except blinks; this was already true since pass 8, and QA3 confirmed it.

**Bot/stage E. Long tasks at open.**
- `FX.to` called `getAnimations()` on every call, and the bot's position read the computed transform every frame; both force a style flush.
- Fix: `getAnimations()` runs once per element, and the bot's place comes from its own springs.
- The remaining cost is "(program)": the browser's own style, raster and blur. JS is now under 5 ms in the profile.
- Before/after at 4× CPU throttle in headless Chromium, which is noisy:
  - pop open: sync 52 ms with 7 long tasks of 50–60 ms before; 52–60 ms with 3–5 after;
  - stage open: 50 ms and 1 task before; 44–66 ms and 0–2 after.
- The flushes are gone, but most of each long task is the browser's own work, so the stutter in a software renderer is only a little better.

## Day bar slider (message 32)

- It holds as many days as the deadlines reach (9 to 31).
- The window comes from the one shared strip position. The bar scrolls so the window stays in view, centred where it can be.
- Dragging the bar carries the window's days under the finger through the inverse of the day map, and the strip follows. Release keeps the speed and snaps card by card on the same spring.
- Its plate keeps a 10 px corner, the window's, so the clip never cuts the window.
- Tested at 0, 1, 5 and 8 deadlines (8 over 20 days: the bar scrolled 315 px with the window in view).

## Also

- **Header:** default 35 % (stepper 29 / 35 / 41).
- **Build stamp:** at the end of the tool strip ("sürüm hash · day.month time", written by build.py).
- **Gren:** a switch, off by default. A 128 px static grain tile is made once and drawn over the pop and overview scrim and the stage veil.
- **Work open/close:** its paths come from the FLIP and corner channels; the only extra frame I noticed was fixed in 1a. No separate 0.25× audit (scope trim).

## Verified

- shoot.js on Kil passes everything, with no console errors. First tappable choice at 276 ms. Full home 1.82 screens with the header at 35 %. 360/430 and laptop are clean.
- Interrupt probe: all 29 checks pass, including the stage ×6 at 110 ms (max opacity step 0.16), the bot tapped during a pop's travel (on top, nothing left), pop close at 140 ms and at rest, and groups of 9/12 ×40.
- Shared-element probe: 7 source types × open and close, plus close after Bitti, at 390 full, 360 light and 430 full scrolled: no failure. Frame 0 Δrect ≤ 0.02 px, ground equal, scrim monotone and never early, last frame ≤ 0.5 px, no leftovers.
- Radius probe: 11/11.
- Bar slider: 0, 1, 5 and 8 deadlines.
- Reduced motion is clean.

## For the native build

- **Pop:** the touched view is the shared element. Its frame, corner radius, background and shadow interpolate on one spring to the card's: the pop spring, about 0.38 s, slight bounce. Its own content cross-fades with the card's inside the moving shape. Close runs the same progress back to the source's current frame and form.
- **Scrim:** the blur and dim behind it are bound to that same progress (not a separate timer), and so are the sentence and choices. Reversing at any point keeps continuity.
- **Day bar and strip:** one position value, driven by either drag, with momentum and snap-to-card on the stack spring (about 0.42 s). The bar shows the days the deadlines reach. The window spans the days of the two visible cards, interpolated with the position. The bar scrolls to keep the window in view.
- **Work open/close:** the backing grows from the low plate (title and progress line, leaf beside) to the compact week graph. The segments become columns as the same views, in size and corners on the stack spring. Today's share's top corners go 18 → 8 px as it attaches; the rows below follow the live height.
- **Stage:** its opacity (and veil) runs on the scene spring from wherever it is.

## Technical state (delta)

- **Sound:** one pop driver replaces three paths (hook, A branch, rev branch); a probe covers 7 source types × open/close at 360/390/430.
- **Sound:** the bot's layer and moods are derived from state, with owners; nothing stays set by a handler.
- **Fragile:** the source clone copies the source's DOM at tap time. A source with live parts (an animating mark) is frozen in the clone during the motion.
- **Fragile:** the day map's inverse assumes the cards are ordered by day; they are by construction.
- **Risky:** the first frame of a pop still costs native blur and raster time in a software renderer. Not measured on an iPhone.

## Weakest part

The first frame of an open on a slow device. The JS is cheap now, but the browser's blur setup is not, and that is outside what the skeleton can fix.
