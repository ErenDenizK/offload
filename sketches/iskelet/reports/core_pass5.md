# Core pass 5: the one version as one skin ("Kil")

The owner's decided parts are built into the skeleton as one skin, Kil. The shell now opens on Kil. Düz stays in the picker as the plain reference.

**Contact sheet:** `.shots/core_pass5.jpg`. The 12 frames, in order:
- light home and full home;
- group of 4, mid-open and open;
- group of 9, mid-open and open;
- work, mid-morph and open (the closed form is in the full-home frame);
- deadline strip mid-slide;
- deadline overview;
- stage listening over the blurred home;
- a pop.

**Other frames and probes:** `.shots/core5/`. Older probes: `.shots/core1/` to `core4/`.

## Verified

- **`build.py`:** builds. The old Kil is out of the build: `themes/kil_old.js`, skipped by a small rule in `build.py`.
- **`shoot.js`, run on Kil:** all checks pass, with zero app console messages. Of note:
  - two row type sizes (16 / 13.5);
  - no chevrons;
  - no rail;
  - header at the same y on light and full days;
  - tap → menu 269 ms;
  - unscrolled pop;
  - stage over the home in every phase;
  - history scroll;
  - tour 4.6 s;
  - 360 / 430 widths and the pop menu above the fold;
  - controls outside the phone;
  - theme test.
- **Probes:**
  - interrupt: 12/12;
  - themes: all five load and run on their paths without errors;
  - reduced motion: still, complete picture; menu 59 ms, tour 1.3 s;
  - sound: tick at 85 ms after the tap;
  - travel: clean.
- **Group morph** (`core5/groups.js`), adding things to Ev:
  - 4 things → half rows;
  - 8 → half rows;
  - 9 → squares, with longer names as full rows.
  - Through the 8 → 9 step the 8 elements stay the same DOM elements; the largest per-frame change is 14 px, and a piece shrinks smoothly from 169×84 to 83×84.
- **Work morph:** the backing grows from 330×77 to 350×147 and a column from 6 to 39 px, frame by frame over about 300 ms (`core5/morph.js`).
- **Frame times**, on software GL in a container (not a phone):
  - Kil's two-pass light holds the UI at 60 fps (median 16.7 ms) at Q3, Q2 and Q1;
  - the background draws at 30 fps as asked;
  - 2D fallback: 30 fps;
  - Q0: still.
- **Packed home:** **1.87 screens** with the header fixed and the strip added. Pass 4 was 1.67; the strip costs about 0.2 screens.

## What I built, by stage

### Stage 1: the skin (`themes/kil.js`)

- **Palette:** Erik ve kayısı tokens. The two new area slots, `tag-apricot` and `tag-rose`, are now core tokens.
- **Rows:** 16 / 13.5 px.
- **Marks:**
  - The refined Yıldız family, ported from material2 (family b), through a new core hook `marks.render(slot, state)`.
  - States: open, done, undated (quiet and waiting rows), dropped, and share closed (the cream tick bead).
- **Areas:**
  - Every thing has an area (`AREAS` / `AREA_OF` in core). The area gives the slot, so the shape and colour.
  - The area's name opens the detail line, in the area's colour.
  - Inside a group whose things share one area, the name is not repeated on each piece.
- **Calendar leaf:**
  - On every thing with a deadline, and only there.
  - The time or the days left sits beside it ("23:59", "5 gün", "geçti").
  - A work's leaf sits on its backing, not again on its share.
- **Bot:** Kil's apricot clay bot, added as a rig design `kil` (`form: 'clay'`).
  - Clay radial gradients, bead eyes with a catchlight, blush.
  - All rig moods and postures work on it.
  - It is the skin's default.
- **Buttons:** the old Kil's cream clay menu parts, the menu head and the controls.
- **No edge glow anywhere.** Core's "placed" glow ring became a soft inner light at the mark.
- **Background, on the engine:**
  - "Dip ışığı" on "Işıkla beliren kil", both from `light2`.
  - Tuning from there: swell 1.12, speed 1.12, scale 0.95.
  - Listening lifts the swell a little.
  - Thinking: the waves nearly stop and one broad pool gathers.
  - Settle: the light gathers briefly where it happened. No rings.
  - Half-resolution light pass, a device-pixel composite with the clay tile, 30 fps, the 2D pools as fallback, and a still frame under reduced motion.
  - Plates carry no texture.
- **Stage highlight:** option A "Aydınlık zemin". A lighter ground drawn as the words are caught, caught words bright, uncaught words stepped back, no bar.
  - It is swappable through one token set: `--kil-hl-ground`, `--kil-hl-word`, `--kil-hl-dim`, plus one CSS block (`HL`) in the skin.
- **Engine work this needed:** a new two-pass form, `background.passes`, documented in THEME_API §10. Token `grain: 0` turns core's grain off.

### Stage 2: groups

- **Keyed patching instead of `innerHTML`** (`patchFlow` in core):
  - Elements are matched by `data-k` across the whole flow, so a thing that changes parent stays the same element.
  - Attributes and markup-owned styles are updated; styles written by code and runtime classes are kept.
  - The marks and titles inside a piece are keyed parts (`key#m`, `key#t`).
- **FLIP on the same element:** `FX.shift` moves a channel by the layout change and keeps its velocity.
- **Size morph:** pieces, work columns and the work backing measure their natural new size and spring their width and height (new `w` channel).
- **Closed group:** pile "Dengeli üçlü" (PILES.a: front 21 px, up-right 18 px at 9°, back-left 17 px at −8°, with brightness and shadow), the name and the count.
  - No chevron, no preview.
  - Two darker, narrower layers behind it.
- **Open group:** a 4-column grid.
  - Pieces are squares, half rows or full rows by the measured rule (canvas text width with the skin's own font) and the density step (b4, then b1 at 9 or more).
  - CSS `order` puts the fitting pieces first, without moving them in the DOM.
  - Sub-lines appear only on rows.

### Stage 3: works with shares

- **Closed:** the share row is in front. The backing is narrower and darker, with the title, the leaf, and the thin segmented line (one segment per day, as long as its hours).
- **Tap the backing:**
  - It morphs to full width and the week graph height.
  - The same segment elements become the columns (real heights).
  - The labels line shows day and number together ("Paz **4**"), under the columns.
  - Done, today and remaining are in different colours.
- **Tap again** reverses from wherever it is.
- **In the open state**, the title is the way to the work's pop.
- No behind-plan display, no step-task form.

### Stage 4: deadlines

- **The Teslimler stack is gone.** Deadlines are in the strip under the day line, above "Bugün".
- **Cards:** leaf with time or days left, name (two lines), area. Two and a half visible; the strip bleeds to the screen edge.
- **Slide:**
  - Drag with momentum; it snaps card by card on the `stack` spring, keeping the release velocity.
  - Wheel and arrow keys also move it.
  - The card peeking at the right edge sits back a little (scale 0.965, slightly darker).
  - A drag swallows only its own click.
- **Card tap:** opens the thing's pop, with the same menu as its home entry, grown from the card.
- **Overview:** the label or the end card "Hepsi" opens it, over the blurred home, as a calendar list by day (leaf, day, days left, rows). It grows from and shrinks back into the strip.
- **No deadlines:** one quiet line.

### Stage 5: one animation language

- Written as "One animation language" in SPEC and THEME_API §10.
- The rule: the same element moves; one family of springs; containers and their children move together; coming forward means the home stays where it is, blurred, and the thing grows out of what was touched; everything interruptible.

## Decisions I made

- **Areas** for the fake data:
  - Okul: lessons and projects;
  - Resmi işler: Burs, Pasaport, Kira;
  - Ev: Duş, Masa, Çamaşır, Çöp, Pil;
  - İş: Staj;
  - Kendim: shopping, Saç, Bisiklet, Diş, Haftalık plan;
  - Sosyal: Annemi ara.
- **The strip shows deadlines from today on.** A passed one (Burs) stays in today as before, with a leaf and "geçti".
- **The overview grows from the strip as a whole,** not card by card.
- **The "placed" glow is now an inner light, not a ring:** EYE forbids edge glow, and the old ring was one.
- **Thinking pool:** it sits where light2 put it (the upper middle of the stage), not at the bot.

## Not built, or noted

- **Overview close:** the overview returns into the strip, but individual cards do not travel back to their own positions.
- **Legacy skins:** Sakin, Sıcak and Minimal are no longer maintained. They load and run without errors, but the new structures (pile, pieces, strip, work backing, leaf) appear in core's neutral look inside them. Not fixed, as asked.
- **Not in scope:** the vertical day line, the final highlight, bot customisation.
- **Unmeasured:** frame time on a real phone. Software GL here is not a phone.

## Changes to shared contracts

- `core.js`:
  - areas;
  - the marks hook;
  - leaf;
  - keyed patching with morph FLIP;
  - pieces;
  - work front;
  - strip and overview;
  - the two-pass engine;
  - rig design `kil`;
  - test seams `_add`, `_open`.
- `core.css`: the matching structure CSS; no chevrons.
- `shell.html`: opens on Kil; updated notes.
- `shoot.js`: the chevron check is now "no chevrons".
- `SPEC.md`: the pass-5 structure and "One animation language".
- `THEME_API.md`: new §10.
- `build.py`: skips `*_old.js` (one line).

## Weakest part (my honest read)

The full home. With the strip near the top and leaves on every dated row, a full day is 1.87 screens, and the first screen ends at the work and its share. The rows below (Burs, the groups) are only reached by scrolling, which is the "endless" feeling Eren named. Close second: the open work's week graph is clear, but its labels ("önce 6 · bugün 3 · Paz 4…") are small, and on the full day the share row under it falls into the bottom fade.
