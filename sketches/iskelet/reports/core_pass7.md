# Core pass 7: QA2 findings and the technical round

No look or copy changed in this pass, so there is no sheet. The visible differences are motion only: an opening work no longer doubles text, its graph now grows instead of snapping, and the ✕ is tappable earlier.

## A. QA2 findings (each re-checked against today's code)

1. **TypeError in FX.tick and groups left half open: fixed at the cause.** A group's things start on a stagger (`FX.to` with a delay), which leaves a "waiting" placeholder on the element. When the element's previous motion ended, the tick tried to resolve that placeholder, which has no cue list. The throw stopped the whole tick, so every other element froze mid-motion; that froze motion is the half-open group. The tick now leaves a waiting motion alone. The interrupt probe gained the case: groups of 9 and 12, reversed at 300–1000 ms, 40 runs. Result: 0 half states, 0 errors.
2. **Opening a work: rows lagged, the graph snapped. Fixed.** The cause was in render's FLIP. Each element was measured after its parent had already been shifted, so a child received the parent's movement twice (the share's title slid over its own detail line). Rows below were also measured against the card's new size, then pushed twice. Now every rect is measured before anything moves: size morphs at their natural new size, everything else with the morphs held at their current size. The rows below then simply follow the card's live height on the same spring. The graph box (`.o-work-days`) is now a size morph, so it grows. Measured per frame with the new small form, light and full: 0 overlapping frames, the gap from the share to the next row is constant, and the box grows in 1–2 px steps.
3. **✕ not tappable while visible: fixed.** While the card's parts fade in (opacity below 1), each part forms its own stacking context, and the "kind" line drawn after the ✕ covered it for hit-testing. The ✕ now has `z-index: 2`. Probe: the ✕ is hit-testable in every visible frame of the overview, and of the pop after its first 22 ms (in those frames the card is still clipped to the row). A real tap at 140 ms reverses the opening for both.
4. **Minors: not changed.** Rapid group reversal crosses pieces (text overlaps up to about 0.5 s); fixing it means reworking the gather choreography, which is not cheap. The reduced-motion strip card 5 px leftover did not reproduce.

## B. Technical round: what I cleaned

- Unmaintained skins (Sakin, Sıcak, Minimal, the old Kil) moved to `themes/old/`, out of the build and the picker. The picker now shows Düz and Kil. shoot.js depended on none of them; its theme-swap test uses its own throwaway theme and Düz. `dist` went from 448 KB to 331 KB.
- Dead code removed: the rail and chevron branches in the stack hooks and `setStack`/`toggleStack`, the "shape" stack case, a chevron still rendered inside past days, and about 40 CSS rules for classes nothing renders any more (rail, old shape line, band, minibar, old pinned head, steps line, chevrons). `railOpen` was renamed `dayOpen`.
- Two frame loops ran for ever: a pending "still frame" request survived when the background loop started, so the app's frame loop ran twice per frame. Fixed; at rest there are now 2 rAF loops (the background, capped at 30 fps; the bot's breath).
- The bot rewrote its fixed outline on every frame (three `d` attributes); it now writes it once.
- `will-change` was removed from the day line's pieces. They were permanent layers inside the masked home, and the springs only need a transform while they move.
- The bot study's clay rig, its life loop and its shell controls had already been removed in 6b; I checked that no references remain.

## Verified

build.py: shoot.js on Kil passes everything with no console errors, including 360/430, laptop, the theme test and the second instance. The interrupt probe passes all 22 checks. Reduced motion is clean and Düz still loads.

Cost at rest, measured in headless Chromium on software GL, so the absolute numbers are high: script time is 23 ms per second. Most task time is the software-GL light at 30 fps. Layout plus style work is 13 ms per second. The bot redraws 60 times a second.

## Technical state (one minute)

- **Sound:** one spring motion system; every motion can be interrupted, and 22 interrupt checks cover it, including the owner's work bug and the 40-run group case.
- **Sound:** one skin (Kil) plus one plain reference (Düz). The build is two theme files and 331 KB.
- **Sound:** nothing loops or repaints when nothing moves, except the light at 30 fps and the bot's breath.
- **Fragile:** `core.js` is one 3,358-line file. The home's render, the stage and the pop flow are tightly coupled, so a change in one can break another; every pass needs the full probe run.
- **Fragile:** the old theme contract (own motion hooks, own background, own bot) is still supported in code but no live skin uses it.
- **Removed:** the old skins (kept in `themes/old/`), the rail, the chevrons, about 40 dead CSS rules, the bot study code, and the duplicate frame loop.
- **Risky:** the flicker fix and the background's real cost are unverified on an iPhone.
- **Risky:** the bot breathes at 60 fps even at rest; 30 fps would be enough when nothing happens.
- **Risky:** the home's bottom fade is a CSS mask on the scrolling list, which can be costly on Safari while things move.
- **Files:** `.shots/` is ignored by git on purpose (350 MB of frames). `.qa2/` is not ignored: keep its scripts (runner, sampler, matrix) and snapshot. `results/`, `results2/` and `shots/` (8 MB) should not be committed; they need a `.gitignore` line, which is outside my files. In `.shots/`, `core5/` and `core6/` hold the live probes (lib, interrupt, flicker, workopen, g9, rest, hitx); `core1`–`core4` are history and safe to delete. I deleted nothing.

## Shared contracts changed

THEME_API §12 (new): what the build holds, the measure-before-move rule, the delayed-motion rule. build.py: `themes/old/` is out of the build. core.js and core.css: the fixes above.
