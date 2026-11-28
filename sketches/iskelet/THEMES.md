# Themes on the skeleton — shared brief (round 2 of the visual language)

Four makers each write ONE theme for the İskelet prototype. The structure is
fixed (`SPEC.md`); the theme contract is `THEME_API.md`; `theme-base.js` is
the reference implementation. A theme is one file:
`sketches/iskelet/themes/<id>.js`. Nothing else is edited.

## What Eren said about round 1 (read `docs/eren/…dictation_3_visual.md`,
`…dictation_5…`, `…dictation_7…` in full; this is only the index)

- A visual language is the whole atmosphere, not a palette: feeling,
  material, light and shaders, background, motion, typography with sizes and
  alignment, and the feeling of every single component.
- **Texture belongs mainly to the background,** as a live, optimized,
  high-resolution material. Not every surface is textured; never the same
  texture everywhere; textures are quiet and must not shout (Keçe and
  Mürekkep failed here; Kil's barely visible grain felt real).
- **The home has a moving background.** It must mean something, not be a
  blur.
- More **pastel and warm**, on a dark base. Dark only.
- Things must separate clearly from each other; a single small thing must
  read as its own thing.
- A highlight that wraps closes on each line (rounded ends per line).
- The choice menu is one bubble split into parts with flat inner joins,
  stacked vertically.
- The top third of the home is empty of text; the space belongs to the
  background.
- No fake glass. No flag or badge repeated on every thing.

## The four themes

| id | Name | What it is | Take | Avoid |
|---|---|---|---|---|
| `minimal` | Minimal | The current quiet system made beautiful: near-monochrome. The background is a single-hue gradient at very high quality with soft light, glints and fine grain. **The light reacts to speech and sound**: it breathes when the bot listens, follows the words, calms when thinking, opens when things settle. | The cleanliness of the base theme; Eren's own first idea of "a light that drifts", now a light that listens | Flat grey; any texture on surfaces; decoration |
| `sicak` | Sıcak | The current system plus warm, soft pastel color and a little texture: the version "closest to us" and to the original brief. Sand, peach, sage, butter, soft blue on a warm dark. Friendly, rounded, generous. | The warmth and pastel softness Eren likes in Tolan (as a feeling only, never its look or characters); the clarity of the base structure | Clay everywhere; childishness; a light theme |
| `sakin` | Sakin | From round 1 "Su": the calmest. The background IS the material (deep green-black water with slow caustic light); everything on it is spare and clear. This round it must gain what Su lacked: more color, more substance and detail in components. | Su's stillness, its background, its question menu and grouping | Monotony; hair-thin, detail-less components; half-fake glass buttons |
| `kil` | Kil | From round 1 "Kil": the joyful one. Matte pastel clay objects with soft shading, the best bot character and reactions, roomy parts, squash-and-recover motion. This round it must become calmer and fit the structure: clay only on things that are alive (the bot, the thing you touch, the menu that speaks to you), a background that moves and means something (not a blur), and small things that read as real things. | Kil's palette, bot, question scene, share bar with sizes, menus and buttons | Everything-is-clay maximalism; a meaningless blurry background |

Round 1 studies to mine for technique (not structure):
`sketches/directions/{su,kil,murekkep,kece}.js`.

## Every theme must cover (through the API, not by restructuring)

Tokens (color, type families and scale, spacing unit, radii, blur, depth,
durations, easings) · the background painter with its reactions to events
(scene, settle, spread/gather, pop, stage, listening, thinking) · the bot in
every state (idle, listen, think, speak, travel, settle, nod) with real
charm at 56 px · every motion hook where your character differs from the
default (settle, pop, spread, gather, land, word, highlight, menuStep,
travel) · CSS skins for every component class listed in `THEME_API.md`,
including the pinned card and its band, share rows, stacks, the quiet forms
(done, dropped, closed share, no-date — these must be told apart at a
glance: the skeleton's maker found them too similar), the two stacks
"Teslimler" and "Bekleyenler" (must not look identical), the pop, steps,
the menu bubble and its parts, lyric lines and the highlight, heard rows,
the small stage controls, the past pop.

Show the open question "choice parts full width or small" by making your
own decision and saying why in your report.

## Checking

Build with `python3 build.py` (it includes every `themes/*.js`) and drive
with `node shoot.js --theme <id>` (see its options). Read your frames at
390×780 for: home light and packed, a stack mid-spread, the pinned card,
a thing popped open with the menu at two levels, the stage listening /
waiting / thinking / heard, the bot placing things. Judge as a designer:
is it beautiful, calm, unmistakably yours, and does every component still
read clearly? Text contrast AA. Smooth at 60 fps on a laptop; the
background pauses when hidden; reduced motion gives a still, beautiful
state. Zero console errors, no clamp warnings left unexplained.

If the API cannot express something your direction needs, do not edit
core files: work around it in your theme and report exactly what was
missing.
