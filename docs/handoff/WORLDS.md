# Worlds: the brief for the native build

For the Mac session. The cloud half is done: the approved worlds are data and generated Swift. What is left is the
app's half: reading every colour from the current world, the light renderer, and where the choice lives.

Feeling it serves: the room is his. He picks a material and how full it is, and the whole app turns with it in one
continuous movement, never a cut. Nothing about a world may make a thing harder to read.

## 1. What is approved

| World | Stops on the fullness slider (0 → 1) | Light | Floor |
|---|---|---|---|
| `stone` | Erik ve kayısı (0, today's app) → Lamba (0.5) → Mücevher (1, retuned plates) | `seafloor` (today's) | `kil` (uMat 1) |
| `water` | Lagün (0) → Derin deniz (1); plates "ıslak cam", coral marks | `curved` ("kıvrık") | `kum` (uMat 2) |

Wood is not approved and is not in the data. The world picker and slider interaction have no verdict yet
(`docs/handoff/README.md`); mark calibration (ledger T72#1) and onboarding are not part of this.

## 2. What exists

| File | What it is |
|---|---|
| `design/worlds.json` | The authored worlds, exported from the sketch by `design/extract_worlds.js` (runs the sketch's own sources; no copied numbers). Per stop: `values` (59 fields), `derived` (the final colour of every plate state, for the checks), `from` (the sketch line), `pins`. |
| `ios/Offload/Offload/Generated/Worlds.swift` | `WorldID`, `LightFunction`, `FloorID`, `struct World`, the stops, `World.world(_:fullness:)`. Foundation only, no SwiftUI, no Environment. `Tokens.swift` is byte-for-byte unchanged. |
| `design/reference/assets/light_curved.glsl` | The curved light as a standalone light pass, uniforms and per-pixel cost in its header. |
| `design/gen_worlds.py` | Generator and the same maths in Python (used by `design/test_design.py`, `design/completeness.py`). |

Regenerate: `node design/extract_worlds.js && python3 design/generate.py`. Check: `python3 design/test_design.py`.

## 3. How to read a World

```swift
let w = World.world(.water, fullness: 0.4)     // or World.stone(0), World.water(1); fullness is clamped to 0…1
w.palette.fg            // ink, surface, surface2, surface3, fg…fg4, on, accent, control, line, line2, scrim, stageVeil
w.room.top              // top, mid, deep, light, glow: the shader's cTop, cMid, cDeep, cLight0, cGlow
w.marks[.okul]          // the six area marks (replaces Tokens.areaColor)
w.derive(.plateGround, area: .okul)   // every Tokens.Role, mixed with this world (replaces Tokens.Derive / Role.apply)
w.resolve(paint, area: a)             // a Paint of Tokens.Surfaces in this world (replaces paint.resolve(a))
w.repaint(c)            // one literal colour of Tokens.Surfaces / Shadow / Marks.gradients in this world
w.repaintBot(c)         // the same for Tokens.Bot.gradients and the fills of Tokens.Bot.elements
w.stackGround           // + stackLayer1, stackLayer2, workBack, stripBox, popCard: the box mixes
w.light.function        // .seafloor or .curved; w.light.floor.material is uMat
w.light.swell           // + scale, speed, warm; w.light.lightT(time) is the light pass's uT
World.stops(.stone)     // the named stops, for the slider's labels
```

Between stops every colour is mixed in OKLab (`RGBA.mix`, alpha-weighted) and every number linearly. The light
function and the floor belong to the world and never change inside it. At a stop the value is the stop itself.

`repaint` maps a literal by its sRGB bytes: a colour that is a stone(0) value of a role (text, surfaces, the shadow
ink `#08040e`, the highlight `#fff0e4`, the cream parts, the marks, the box mixes) becomes this world's value of that
role and keeps its own alpha. The clay's warm whites, black and transparent are the same in every world and come back
unchanged. In stone(0) every colour comes back bit for bit, so step 1 below cannot move a pixel.

Three places where `repaint` is not enough, because the world changes more than the colour. Read the field:

| Field | Where | Today |
|---|---|---|
| `w.material.rim` (colour and alpha) | the top rim of plates: the `inset 0 1 0 0` highlight at 0.067 in `Tokens.Surfaces` row, rowPassed, rowPlaced, share, shareAttached, group, groupOpen, popCard, popHead, heardRow, dayStack, exRow, overviewRow, pastStack | highlight at 0.067 |
| `w.plates.quietGround`, `w.plates.quietRim` | `rowQuiet`: its ground and its 1.25 pt rim | transparent; highlight at 0.11 |
| `w.plates.dayBarWindow` | `stripWindow` ground | fg at 0.08 |

One colour of today is three roles: `#f4b08e` is the accent, the Sosyal mark and the bot's body. `repaint` reads it as
the accent (that is what the literal is in `Tokens.Surfaces`), `repaintBot` as the body; the mark is `w.marks[.sosyal]`
(so `Tokens.Marks.Ring.slotColor` must be built from `w.marks`, not repainted).

## 4. What must change in the app

1. **One current world.** A single value (`WorldID` + fullness `Double`) owned by the app model, persisted in
   UserDefaults next to the engine choice; views get `World` through the SwiftUI environment (yours to write).
   Changed in Settings → Ortam; later also in onboarding.
2. **Every colour from the world.** No view reads `Tokens.Palette`, `Tokens.Derive`, `Tokens.areaColor`,
   `Tokens.Background.Colors` or `paint.resolve` directly (about 146 call sites today, `grep -rn "Palette\.\|Derive\.\|areaColor\|resolve(" ios/Offload/Offload --include=*.swift | grep -v Generated`).
   `Theme/Style.swift` (`style(for:area:)`, `Grounds`) and `Motion/Morph.swift` are the two funnels. Layout, type,
   motion, haptics and sound stay on `Tokens`: a world never changes them.
3. **The light renderer** takes the world: `uSw`, `uSc`, `uT` from `w.light`, `uWarm = w.light.warm`,
   `uMat = w.light.floor.material`, the five room colours from `w.room`, and the light pass chosen by
   `w.light.function`. The sand floor (`kum`) draws specks whose two colours are literals in the reference composite
   (`vec3 sc = mix(vec3(1., .82, .64), vec3(.8, .72, 1.), step(.5, T.a))`): replace them with two uniforms fed by
   `w.material.speckWarm` / `speckCool` (the sketch's `cSpkA`, `cSpkB`). Sand also needs the tile's green, blue and
   alpha channels, so the raw tile decode noted in `LightView.swift` (today only the tooth export is loaded).
4. **BotView**: every gradient stop and fill through `w.repaintBot`.
5. **A change of world** cross-fades two pictures of the light (each world keeps its own light pass and floor) while
   the colours interpolate; the sketch does this on one critically damped spring (stiffness 90), interruptible.
   Inside a world the slider only moves the fullness: one picture, no cross-fade.

## 5. Order, in small steps

| Step | Do | Accept when |
|---|---|---|
| 1 | Plumb `World` through the environment with `World.stone(0)` fixed. Replace the call sites of §4.2–4.4. No UI. | Every parity golden compares exactly as before the change (`ios/scripts/capture_sim.sh` + `compare.swift`: same numbers per region, not just "passes"); the unit test `World.stone(0).derive(r, area: a) == r.apply(Tokens.areaColor(a))` for all 90; no `Tokens.Palette` read left in a view. |
| 2 | Fullness on stone: a debug slider first (Gallery), then Settings → Ortam. | At 0 the goldens still compare exactly. At 0.5 and 1 a screenshot of home beside `sketches/worlds/shots5/live_tas_050.jpg` / `live_tas_100.jpg`. Dragging 0 → 1 → 0 shows no step and no hitch (Animation Hitches). Eren's hand. |
| 3 | Water with the existing light: `World.water`, sand floor (raw tile, speck uniforms), light pass still `seafloor`. | Home at 0 and 1 beside `live_su_000.jpg` / `live_su_100.jpg` for plates, marks, text and floor (the light differs, by design of this step). Stone at 0 unchanged. |
| 4 | The curved light in Metal from `light_curved.glsl`, line by line, as the first port was done. | Same frame as the GLSL at a pinned `uT` (p95 ΔE ≤ 8, the light's tolerance in `docs/native_parity.md` §7). Measured on the device: light + composite GPU ms at Q2 against the 2.0 ms budget, and the hitch count over a 10 s scroll, written to `design/reports/perf/`. If over budget, say so before tuning anything. |
| 5 | World change (cross-fade of two light pictures) and the picker. | Waits for Eren's word on the interaction. |

## 6. Checks that exist (run here, pass today)

`python3 design/test_design.py`: the export is current with the sketch; every field at every stop; stone(0) equals
`design/tokens.json` for 154 values (57 fields with a counterpart in tokens.json, the light, the floor, 95 plate
finals), 0 differ; `Worlds.swift` compiles in Swift 6 and `World.stone(0)` equals `Tokens` in Swift; the Swift and the
Python interpolation agree at five fullness values (1540 values, worst 0/255); contrast at fullness 0, 0.5, 1:

| | body text ≥ 4.5 | marks on plates ≥ 3 | six marks ≥ 0.07 apart |
|---|---|---|---|
| stone 0 | 5.09 | 4.64 | **0.047 known** |
| stone 0.5 | 5.09 | 4.18 | 0.075 |
| stone 1 | 5.09 | 3.52 | 0.100 |
| water 0 | 4.98 | 3.26 | 0.120 |
| water 0.5 | 4.98 | 3.27 | 0.120 |
| water 1 | 4.99 | 3.29 | 0.120 |

(lowest value of each kind). **Known, not hidden, not fixed:** today's own palette fails the sketch's distance rule in
three pairs: Resmi/Kendim 0.047, Kendim/Sosyal 0.059, Ev/Sosyal 0.065. It is the owner's palette and his call (mark
calibration is open); the test prints it as KNOWN on every run and fails if it ever stops being true unnoticed.

## 7. Where the data is not the sketch, and what is not carried

- **Stone(0) is today, not the sketch's Erik.** In six fields the sketch's Erik differs slightly from the skeleton;
  the stop keeps today's value and `worlds.json` lists the sketch's under `pins`: the highlight ground's base
  (`#2a1f2c`, sketch `surface2`), the rim's alpha (0.067, sketch 0.065), the day bar window (fg, sketch highlight),
  today's pill inset (`#321830`, sketch the shade), the cream's second shade (`#5a3c46`, sketch one shade), the bot's
  glow tone. Toward Lamba they interpolate to the sketch's values.
- **Container knobs are continuous here.** In the sketch a knob a stop does not set (box, rim, quiet plate) snaps at
  the midpoint between two stops; here the default is written out (box = the room's deep, quiet ground transparent) and
  interpolated, so between Lamba and Mücevher the quiet plate fades in. He asked for a continuous passage (T72#3);
  it has not been seen by him in this form.
- **Not judged in the sketch, so today's colour in every world:** the stage's caught / highlighted word ink
  (`20,10,24`), the share surface's `244,234,217`, the unused sage slot. The sketch shows the home only: stage, pop
  menu, overview and past in water are untested by eye.
- **The curved light does not react.** In the sketch it ignores listening (`uListen`) and a thing settling (`uSet`);
  only the thinking pool applies. How water's light answers those is not designed.
- **Menu cream is one cream.** The menu's body, low, chosen and head colours are literals in the sketch, the same in
  every world; only the cream's top, the leaf's bottom and the cream shade change. Carried as fields anyway.
- **Not carried at all:** the sketch's `uBelow` (glow from below) and `uDap` (bank sharpness), both 0 in every approved
  stop; wood; the per-world sound filter.
