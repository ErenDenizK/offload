# App icon through Codex CLI with GPT image (T135)

One run, no rounds. Ask Codex CLI to generate the pictures with its image tool (GPT image) and save them as PNG.

**Reference to attach:** `sketches/icon/export/offload-icon-tas.png` (the icon drawn in SVG that is in the build today). Same concept and logic, a new rendering: not a copy of its pixels.

**Prompt (send as is):**

> An iOS app icon, 1024 × 1024, full-bleed square (no rounded corners, no border, no text, no letters; iOS masks the corners itself).
> One character: a small soft ball of clay, apricot-peach, matte with a gentle gloss at the upper left, slightly wider at the bottom like a ball resting under its own weight. It is large and rises from the bottom edge of the square so that its lower part is cut off by the edge; about two thirds of it is visible.
> Its face is two tall dark oval eyes set a little apart, each with one small cream catch light; a faint blush under each eye; no mouth, no nose, no limbs. It glances slightly up and to one side and is tilted a few degrees, as if it has just noticed you. Calm, a little curious, never cute-toy, never a mascot grin.
> Ground: one plain deep plum colour (dark, warm, near #2b1e2c) with a soft warm light from the upper right, like light on clay. Nothing else in the picture: no objects, no pattern, no shadow shapes behind it.
> Material: hand-shaped clay photographed softly, tactile, not glass, not plastic, not a 3D-render shine. Readable from far away at 60 pixels: the ball and its two eyes must still be clear.
> Make four variants that differ only in: (1) centred, (2) slightly off-centre and a little higher, (3) rising from the lower right corner, (4) as 1 with the eyes reaching very slightly beyond the body's outline.

**Save to:** `ios/reports/icon_gpt_2026-12/icon_1.png` to `icon_4.png`, plus one sheet `icon_sheet.png` showing each at 1024, 180 and 60 px on the plum ground. Nothing goes into the app's asset catalog.

## How it is run (2026-12-14)

The Mac session is archived and no folder of the Mac is offered to the cloud session, so the lead cannot start Codex. Eren runs one command in the repo's folder on the Mac (given to him in chat); Codex reads this file itself.
