# Round 3 pack — the shared system (2026-11-28 night)

Eren's order, verbatim in `docs/eren/2026-11-28_message_12_shared_system_first.md`
and `…dictation_11_skeleton_first.md`, `…dictation_10_scroll_and_opus_count.md`:
no more work on the four unapproved themes; criticize the main system
ruthlessly, component by component and as a whole; take big steps; make the
shared system the best it can be in look, technique, animation, sound,
motion and experience. Everything here is **style-independent**: it lives
in the skeleton (`SPEC.md`, `THEME_API.md`, `core.js`, `core.css`,
`theme-base.js`, `shell.html`) so that any later visual language sits on it.

## What exists
- Structure: `SPEC.md`. Theme contract: `THEME_API.md`. Base theme "Düz".
- Four themes in `themes/` (frozen; they must keep working, nothing more).
- Base-theme frames: `.shots/p-*.png`, `s-*.png`, `w-*.png` (run
  `NODE_PATH=$(npm root -g) node shoot.js` to refresh).
- What four theme makers found missing in the API, plus Eren's stage-scroll
  note: `reports/themes_round2.md`. Mechanical QA: `QA.md` (when present).
- Eren's taste as tests: `docs/eren/EYE.md`. The feeling: `docs/design_brief.md`.

## The judge
Eren's own words in `docs/eren/` and `EYE.md`. Relief is the product:
"Söyle, unut, ben tutuyorum." No guilt, no praise, no red.

## Tracks (run one after another on shared files; text tracks may overlap)
A. **Ruthless critique** of the skeleton on the base theme → `reports/critique_core.md`.
B. **Systems design** (text) → `SYSTEMS.md`: the motion system, the sound
   system, the bot as a customizable system, the background/effects engine
   and its performance budget.
C. **Core pass 1** (one maker): QA + API gaps + Eren's notes + blocking
   items of A.
D. **Core pass 2** (one maker, after B is merged by the lead): build the
   systems of B into core and the base theme.

## Rules
- One writer on shared files at a time. Themes must still build
  (`python3 build.py`) and switch live with zero errors.
- Test controls sit outside the phone.
- Reports: full text to the file named in your brief; hand back ≤150 words.

## Lead's decisions after tracks A and B (2026-11-29)
Critique (`reports/critique_core.md` §6): items 1, 2, 3, 5, 6, 7, 8, 9 are
accepted as written. Item 4: only the wording and the truthfulness are
fixed now (the screen never says something the app is not doing; a
stopped microphone is shown as stopped); how the stage closes and whether
the microphone stays live while waiting are Eren's own design and wait
for him. Items 10, 11, 12 are taste and wait for him
(`docs/OPEN_FOR_EREN.md` 13–16). The "also" list below the twelve is
accepted except tappable heard rows (later).
Systems (`SYSTEMS.md`): accepted as the plan. Build order as in its §6.
The bot: owner customizes form and colour; eyes stay fixed (flagged to
Eren). Grain stays static.
