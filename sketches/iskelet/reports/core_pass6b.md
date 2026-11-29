# Core pass 6, part B: the owner's review, the flicker, a calm bot

Feeling served: relief. One glance tells the day, nothing flashes, and the bot holds things without asking for attention.
Sheet: `.shots/core_pass6b.jpg`. Probes: `.shots/core6/` (interrupt.js, flicker.js, qlog.js, workbug*.js,
marks.js, week.js, zem.js, daymid.js, botg.js, cost.js, reduced.js).

The scope changed three times while I worked. The clay-rig port of the bot study (layers, activities,
wardrobe, controls) was built, then removed completely when the owner's verdict arrived. Nothing of it remains in the code or the shell.

## Flicker (first job)

**Root cause:** `qNow()` dropped the background quality by one step whenever any FX motion ran, so it flipped
q2↔q1 on almost every tap (logged: 6 flips in 3 s of ordinary taps). Each flip called the engine's `size()`.
`size()` assigned the canvas width and height every time, which clears a canvas even when the value is unchanged. With the 30 fps cap, the cleared light canvas could show for a frame: the short flash or darkening.

**Fix:** quality no longer depends on motion (the ladder still adapts to real load). The canvas is resized only on a real change, and after a real change it draws in the same frame. After the fix the log shows one genuine ladder step, then nothing.

A second, separate cause of the work "blackout": a pop that is closing when a new tap lands is detached and kept travelling toward the old source rect (the open work). On the way it showed as an empty dark slab over the home. It now fades where it is, and the closing card's ground fades with its content from 20 % of the way. The owner's sequence (open the work, open its pop, close it, tap the work during the close) is now an interrupt check: the work ends closed and clean, with no card left behind.

I could not see Safari or iPhone frames. Headless Chromium shows no luminance spikes on row tap, pop, group or mark, but it showed none before the fix either.

## Built

1. **Header**: one fixed y at 23 % (the middle of 35 and 14). The "Başlık" button in the tool strip steps through 18 / 23 / 28 %. Light and full: same y (219.4 px). Full home: 1.76 screens.
2. **Day line**: closed, it is the plain sentence of the first skeleton ("**17:00** Grup toplantısı · **19:00** Coffs"): no beads, no string, nothing trailing. A tap sends each time and name on its own spring (FX), with a stagger by row, to two shared left edges. Şimdi, the lengths, "2 sa boş" and "sonrası boş" appear at their rows. It reverses from wherever each piece is. Probe: the height step is at most 21.9 px per frame; after ×7 taps every piece is at its target (offset 0) and at rest.
3. **Work**: the open week graph is compact: columns 6–22 px, labels on one line in the small size (11.5). This overrides 6a's 13.5 labels.
4. **Marks**: the square around waiting things' marks was the quiet row's inset ring (`.o-thing.is-quiet .o-mark-dot`), which beat `.is-drawn` on specificity. Fixed; every mark state checked at 1× and 2×.
5. **Week ahead**: under "Önümüzde", six days side by side. Each day has a bar for how full its fixed hours are, one dot per thing in its area colour, and a warm date when something is due. A tap opens that day's group and carries the home to it.
6. **Highlight**: A only. B and E and the "Vurgu" switch are gone, and nothing in the app is underlined.
7. **Floor**: flat clay by default, with its even tooth plus a trace more where the light falls. "Işıkla beliren kil" is removed. "Zemin" switches between düz kil, deniz kumu and kadife (from light2, with the tile's grain and speck channels ported). The "Işık sıcaklığı" slider runs from the current light to a warmer apricot, never plum.
8. **Bot**: the existing kil rig, unchanged in character; its colour follows the theme. From the study I brought only what is not visible as a change of character: a crouch when a travel starts, a grounded landing squash, the nod (two dips, eyes down), the settle breath after a thing, share or work closes (a breath in, then it sinks and its eyes soften), and the wake (rises, two blinks, a small shake). It has no hands, props, wardrobe or variants. The cost is one SVG attribute write per frame: 60 fps median and p95 16.8 ms with gestures, no long tasks.

## Verified

- shoot.js on Kil: all checks pass, no console or page errors. 360/430 all-open layouts are clean, and laptop has no horizontal scroll.
- Interrupt probe: 21 checks pass, including the day line ×7, the work+pop bug, and bot gestures over a travel. "Past week ×5" failed once in four runs (a timing flake; it passed the other three).
- Reduced motion: the day line and the work carry jump to their end state, with no errors. Sakin, Sıcak and Minimal still load.

## Not verified / not built

- The flicker fix on a real iPhone, and Safari's backdrop-filter behaviour.
- The three bot activities (coffee, note, reading) wait for a separate sample, as asked.
- Pops and header copy were not touched; they are being studied separately.

## Shared contracts changed

- SPEC.md: the "Core pass 6a/6b" section (header 23 %, the plain day line with flying pieces, the week ahead, the compact work, the closing pop, highlight A only).
- THEME_API.md §11: day-line classes (no beads or segments), week-ahead classes, `data-own`, skin options (`setSkinOption`, `u.skin`, Kil's `zemin` and `warm`), `setHeaderY`, the canvas rule, the bot one-shots, and the `_bot` test seam.
- core.js: `qNow` no longer depends on motion; `size()` resizes only on change.

## Gate check (quality_gate.md, exemplars.md)

- **Day line**: every mark has a job (the middle dot separates things). Open, it uses two left edges, two type sizes and no decoration. It avoids the rejected cause (loose gaps, a pointless dot).
- **Work**: closed is the small W3 form; open is short and minimal, the reason the owner loved W3.
- **Week ahead**: fails gate line 11. It is a taste choice the owner has not seen as a sample. He asked for the feature back, but the form is mine, and the notes say so.

## Weakest part

The week-ahead row. Its form was never sampled with him, and it adds about 100 px to the home.
