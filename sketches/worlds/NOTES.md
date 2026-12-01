# Worlds: state for the next agent (read this first)

Pages: `round6.html` is current (wood only); `round5.html` (artifact https://claude.ai/artifact/7TA5UcnJQTEAmmT39vgC3C) is the source of the handed-over stone and water; `round4.html`, `round3.html`, `gallery.html`, `index.html` are history. Build: `build_gallery.py` with a round argument; sources in `gallery_src/`. A round folder may now also hold `page.js` (replaces the gallery's), `page.css` (appended) and `light.glsl` (its own light, uMode 5). Round 6: `python3 build_gallery.py round6`, shots `node shoot_round6.js` (into `shots_round6/`), proposal `node extract_wood_proposal.js` (into `design/worlds_wood_proposal.json`).

## Decided (DL §52, §57, §61)
- Three materials: stone (Erik → lamba → mücevher), water (Lagün → Derin deniz, "ıslak cam" plates, coral marks, the curved light), wood (to be found). Two controls: world and a fullness slider.
- Stone and water are HANDED OVER and on the phone (developer Settings → Ortam): `docs/handoff/WORLDS.md`, `design/worlds.json`, `Generated/Worlds.swift`.
- Kadife and köpük are out. Every world stays dark and inside the clay language.

## Round 6: wood (waits for his verdict)
- Passage çam gölgesi → yosun → a new end; zeytinlik is out (T72#2). Three ends, each shown as the whole passage at 0/25/50/75/100: **A Orman tabanı** (deeper emerald, less light), **B Reçine** (lead's pick: the room stays green, the flecks, rims, cream and bot turn amber, more light; fullness = more sun, as stone's fullness is warmer and richer), **C Sedir** (the room turns to cedar bark; at 75 it passes khaki-olive, the green he rejected: a straight OKLab line from green to brown always does).
- Light "yaprak arası" (uMode 5, `round6_src/light.glsl`): soft round sun flecks on a jittered grid, 2 x 2 nearest cells per pixel, each dimmed and returned by a passing leaf over 10–25 s, the canopy swaying a few points; flecks gather in broad open patches. Per pixel: 4 cells (one h2, one sin, two smoothstep each), 3 vnoise, no exp; the curved light has 11 vnoise and 5 exp. Half resolution, 30 fps. Not measured on a device.
- Plates "reçineli kil": matte clay in the room's own green (round 5's çam and yosun plates, which he liked), a warm resin rim at .15, honey cream. A wood-brown plate was tried and dropped: between a green room and a brown plate the mix passes khaki, and the lilac tint turns brown plates mauve.
- Marks: one wood set for the whole passage (heather, resin gold, fox, bluebell, wild rose, lichen). Closest pair 0.129 (Resmi/Kendim) at every slider position of all three passages; Erik's three pairs are 0.047 / 0.059 / 0.065, wood's same pairs 0.129 / 0.213 / 0.130. Text ≥ 7.3, marks on plates ≥ 3.2 at the five points.
- Light speed, scale and floor are the same at every wood stop, so the slider never scrubs the light.
- `design/worlds_wood_proposal.json`: the recommended passage in the worlds.json entry shape (59 fields per stop, derived finals), produced by running `design/extract_worlds.js` itself with asserted edits. worlds.json and the Swift are untouched.

## The freeze (round 5), found in round 6
- Not a runaway: slider input only sets a target (no new loop), and the two shader programs compile once at load (all light modes are branches of one program).
- The load: two rAF loops each drew the light (the live phone at 30 fps and up to two gallery tiles per frame); every draw copied the WebGL canvas into a 2D canvas (`drawImage`), which makes the main thread wait for the GPU; during a world change the live phone drew two worlds (cross-fade), and water's curved light is the costliest branch; every spring frame rewrote ~60 custom properties on the whole home (style recalc and repaint of every plate shadow). Headless (software GL, 1x): idle p50 16.7 ms; for 2 s after switching to water p50 67 ms with 30 long tasks; while dragging p50 33 / p95 50 ms with 41 long tasks.
- Round 6: one loop; the live phone draws straight into its own WebGL canvas (no copy); the 15 stills draw once each, one per frame; the home is re-dressed only when the value moved; the light pauses out of view or in a hidden tab; one light buffer, freed when the size changes.
- Measured here (headless Chromium, software WebGL, so slow in absolute terms): 20 end-to-end mouse drags of the round 6 slider at 1x: 1475 frames in 59 s (24.8/s), the light drawn on 1460 of them, worst wait for one input 179 ms, frames still coming after; at 2x 6.6–8.7/s (the software renderer, ~78 ms for light + composite at 730 x 1580 whatever the light mode). The same test on round 5 (water) at 1x: 24.3/s. So this machine does not reproduce his freeze; the fixes above remove the structural causes but are **not verified on his phone or browser**.
- Also found: the light's clock is `time × speed`. Where speed differs between stops (stone 1.12 → 1.0 → 1.05) moving the slider jumps the light's phase in proportion to the elapsed time. Round 6 integrates the clock. **The native `World.Light.lightT(time)` has the same form** (`Generated/Worlds.swift`): the lead should decide (integrate the clock in the renderer, or one speed per world).

## Open (T72)
- Wood: his verdict on round 6 (the end, the light, the plates).
- Marks in stone and water are not recalibrated yet (Erik's three close pairs stay KNOWN).
- Presentation: a video or onboarding screens.


## Verdict on round 6 (T90#3): rejected. Wood's ground must feel like EARTH (soil), not a green room. On it, real leaf/tree-shaped shadow graphics: the shadow of leaves, or tree shadows cast on a room's wall. The round-fleck light is out. Round 7 follows this.
