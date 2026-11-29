# Core pass 4: the skeleton fixes from Eren's first review (dictation 13, round 4 track A)

All changes are in core (`core.js`, `core.css`) and Düz (`theme-base.js`); skins inherit them.

**Sheet:** `sketches/iskelet/.shots/core_pass4.jpg`. Panels, in order:
1. light home and full home side by side (header at the same y);
2. the stage over the blurred home, listening and waiting (with the spaced history);
3. Sakin's stacks before and after the layer fix;
4. Düz's work-with-share and stacks before and after;
5. a group mid-open and open;
6. the pop menu before and after.

**Other frames:**
- `.shots/core4/` has these frames and before/after pairs.
- `.shots/core4/skins.jpg` has Kil and Sıcak on the new stack.

## Verified

- `build.py`: passes.
- `shoot.js`: all checks pass, zero app console messages. Its new rules:
  - header y is equal on light and full days (266.2 / 266.2 px);
  - row titles and details use 2 sizes (15 px and 13 px), on both loads;
  - all chevrons share one x (354 px) and sit at their row's centre (offset 0);
  - no left rail;
  - the stage is over the home in listen, waiting, question and heard: home opacity 1, veil `blur(9.6px)`;
  - packed home stays under 2 screens.
- `core1/interrupt.js`, `core1/themes.js` (Kil, Minimal, Sakin, Sıcak, Düz) and `core1/reduced.js`: clean.
- `core2/sound-probe.js`: tick at 85 ms after the tap; the tour line still shows.
- New `core4/travel.js`: clean in all six cases (details under item 9).

## Per item

1. **Header never moves.**
   - I removed the full-day rule that lowered the empty top to 21%; the header now sits at 29% on every day.
   - The full day keeps its other density rules: nothing quiet is pulled into today, later days fold to one line, gaps are tighter.
   - **Honest height:** the packed home is **1.67 screens**. It was 1.59 with the moving header and 2.01 before pass 1.
   - The `shoot.js` limit is now "≤ 2 screens and the header fixed", so it no longer chases 1.6.
2. **The stage comes forward over the home.**
   - The home, pop and scrim no longer fade out under the stage; they only stop taking input.
   - The stage now carries a veil (`.o-stage::before`): token `stage-veil`, `rgba(10,10,11,.34)` dim, blur at 0.6 × `blur` (9.6 px in Düz).
   - The veil fades in and out with the stage, so the home stays visibly there in every phase.
   - The default scene change no longer animates the home at all; only the stage fades.
   - I first tried a 19 px blur with a 0.52 dim. The home disappeared in the frame, so I lightened it.
3. **Air in the stage history.**
   - Exchanges are 28 px apart; a day label sits 36 px above its group.
   - The bot's rows have 6 px between them, a 40 px height and a faint plate.
   - The said line, the bot's line and its rows are 10 px apart.
4. **"The layer behind looks brighter, like a bug". The cause was in core.**
   - `.o-stack-title` had `position:relative; z-index:1`, which makes it a stacking context.
   - Any skin's `::before`/`::after` with `z-index:-1`, meant to sit behind as the "more inside" plates, was therefore painted *over* the title's own background, inside that context. Sakin and Düz both draw such plates.
   - The plate meant to be behind came out lighter and in front, most visibly as the band at the title's bottom edge in Sakin. Eren read it as stacked notifications with a bright back layer.
   - Two lesser contributors in Düz:
     - its plates overlapped the title by 4 px, and two translucent layers add up to a brighter band;
     - the pinned work's container was brighter (0.075) than its rows (0.064), so the container read as in front.
   - **Fix:**
     - `.o-stack` now isolates and carries the plate; the title is transparent and no longer a stacking context, so `z-index:-1` really sits behind.
     - Düz's plates now hang fully below the container without overlapping it.
     - The pinned card uses the same surface as every row; a container is never brighter than what it holds.
5. **Groups: rail removed, one smooth whole.**
   - The rail element and its CSS are gone.
   - The stack is one container with one plate. Closed, the plate is the title's; open, the same plate grows with the body's height spring to hold the children, which keep their own plates inset 8 px.
   - The chevron now turns on the **same spring** through a new `rot` channel written to the independent `rotate` property. Before, it was a CSS transition on its own clock.
   - The body height, the children and the chevron are now one motion, and reversals keep their velocity.
   - The legacy path keeps a CSS transition.
   - The form is left plain and easy to swap for track B: one rule on `.o-stack`.
6. **Pop menu readability.**
   - Parts are 52 px tall (was 48), 16 px text in full `fg` (was 15 px), padded 20 px, 3 px apart.
   - The menu spans the talk column up to 320 px.
   - Düz's parts are lighter (`#2f3034` instead of `#292a2d`).
   - "ya da söyle" is now `fg-2` and aligned with the parts.
   - It is still one bubble with flat joins and the speech-tail corner toward the bot.
7. **Typography.**
   - **Why "Literatür özeti" was larger than "Burs formu":** core gave `.o-share` and `.o-work` titles `fs-title` (17 px), and Düz added weight 620. The size was meant to carry SPEC's "a work is a larger form": this row is a piece of a big work. But the eye cannot read that meaning from a size. It read as random emphasis, and "Literatür özeti" looked more important than a deadline that had passed.
   - **Rule now** (written in SPEC "Type on the home's rows"): on the home's rows there are two sizes only.
     - Every title (thing, share, stack, pinned work, closed form) is `fs-body` (15 px).
     - Every detail is `fs-small` (13 px).
     - A larger size needs a reason the eye can read. The header (date, sentence, sub line) is not a row.
     - A share is now recognised by its second line, which names the work.
   - `shoot.js` enforces it.
8. **Chevrons.**
   - Every chevron (stack and day line) is the same 12 px masked SVG, at `right:16px` and `top:50%` with a −6 px margin, so the visual centre equals the box centre.
   - The old one was a rotated bordered square, translated −70% or −25%, whose visual centre moved with its rotation.
   - Measured: one x (354 px) on every visible row, centre offset 0.
9. **Bot travel stutter.**
   - Probe (`core4/travel.js`): per-frame positions are taken from the runtime's own writes. It flags a jump when velocity changes by more than 30 px/frame², and a stall when the bot stands still and then moves on.
   - Six cases: pop closed while the bot travels to it; pop scrolled during travel; re-render while travelling home; stage open/close ×4 at 110 ms; the placing tour with scrolling targets; resize mid-travel.
   - **Real causes found:**
     - **(a)** `resize()` re-homed the bot *instantly*, and a ResizeObserver callback with no size change fired during stage open. The trace showed 208,577 → 22,347 in one frame.
       - Fix: a no-op resize never moves the bot; a real one lets it glide.
     - **(b)** A dropped frame was integrated whole (up to 50 ms) on a motion's first tick, so the bot leapt on departure when the first frame was busy.
       - Fix: at most 34 ms per tick, and a motion starting from rest takes one frame on its first tick.
     - **(c)** If the pop scrolled during the bot's travel, the bot arrived at a stale slot.
       - Fix: it follows the slot on arrival.
   - My first sampler (rAF, then `setTimeout`) produced false spikes because it ran out of phase with the runtime's tick. The final probe samples the runtime directly.
   - **After:** max velocity change ≤ 21 px/frame²; the longest "stall" is 2 frames, which is the natural turnaround when a travel is reversed.
   - **Not solved here:** frames drop to 33 ms around pop and stage opening in this container (software rendering with backdrop blur and the shader). That is environment cost, but it is the likeliest thing Eren felt as a stutter on a weak device. It needs a device check.

## Not done or noted

- **Frozen skins on the new stack:**
  - Kil and Sıcak keep their own title plates, which now sit on core's container plate. They look like a title tab on a card; nothing is broken.
  - Sakin's plates now sit behind as intended.
  - Minimal still loads.
  - I did not fix skins.
- **Children mid-spread** still overlap as they travel out of the title (frame "group mid"). The form study may replace this anyway.
- The full day is longer than in pass 3 (1.67 screens).

## Changes to shared contracts

- `SPEC.md`:
  - the header is fixed (the full-day rule changed);
  - the stage comes forward over the home;
  - a new section "Type on the home's rows";
  - the stack is one container, no rail.
- `THEME_API.md`:
  - stack: the container plate, the stacking rule for skins, the chevron's `rotate`, no rail;
  - new token `stage-veil`;
  - `.o-stage::before`.
- `shoot.js`: new rule checks, listed under Verified.

## Weakest part (my honest read)

The stage veil is a compromise. With the home visibly there, the large lyric line ("dinliyorum", the first words) sits over the blurred header text, and at 9.6 px blur the two compete slightly in the listening frame. Stronger blur makes the home vanish, which is what Eren rejected. The right balance is his to feel, so the notes ask him one question about it. Second: the stutter I can measure here is mostly dropped frames from software rendering. The jumps I found and fixed are real, but I cannot prove smoothness on his phone.
