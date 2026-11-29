# Core pass 3: the background engine, plus two review fixes (SYSTEMS.md §6 step 3)

**Contact sheet:** `sketches/iskelet/.shots/core_pass3.jpg`. It shows, in order:
1. home idle;
2. listening (the light leans to the words);
3. thinking (the room dims, time almost stops);
4. a whole work settling (two rings in sage, mid-ripple);
5. pop open (the room dims behind the card);
6. the forced 2D fallback mid-ripple;
7. the reduced-motion still;
8. the mood row: Fener at 43 px and 33 px, in rest, listen, think and speak.

**Frames:** `.shots/core3/`.
**Probes:** `.shots/core3/frames.js` and `still.js`; `.shots/core2/perf.js`; `.shots/core1/interrupt.js`, `themes.js` and `reduced.js`.

## Verified

- `build.py` and `shoot.js` pass with zero app console messages.
  - `shoot.js` now counts "GL Driver Message … ReadPixels" lines separately. That is Chromium's software GL reporting its own screenshot readback, not the app. It printed 4 of them.
- The pass 1 and 2 numbers hold:
  - tap → menu: 237 ms;
  - tour: 4.6 s;
  - packed home: 1.59 screens;
  - 360 px menu: above the fold;
  - sounds: tick at 90 ms after the tap.
- `interrupt.js`: 12 of 12. Stack reversal stays continuous (max 15.9 px/frame).
- `themes.js`: Kil, Minimal, Sakin and Sıcak run untouched on their own canvases (legacy `create`) with no messages. Düz runs on the engine.
- `reduced.js`: works. Reduced motion is Q0 and gives a still, complete picture: the lamp, the grain, a still bot pose.
- Tour line now shows with the demo: "İkisi Ev'de, ikisi bugünde, biri Bekleyenlerde."

### Frame times

Software GL (SwiftShader) in a container; **this is not a phone**. Each row is a 3 s sample at 390×780 and dpr 1.

| Setting | Light pass | Median frame | p95 | Background draws in 3 s |
|---|---|---|---|---|
| Q3 forced | 293×585 | **50 ms** | 50 ms | 136 |
| Q2 (default start) | 195×390 | 16.7 ms | 33 ms | 260 |
| Q1 | 195×390, 30 fps | 16.7 ms | 16.7 ms | 90 (30 fps) |
| 2D fallback forced | ½ resolution canvas | 16.7 ms | 16.7 ms | 362 |
| Q0 | still | 16.7 ms | 16.8 ms | 0 (events only) |

- Per-draw time with `gl.finish` measured 0.1 ms. SwiftShader does not block on finish, so the frame interval is the honest number.
- Q3 is too heavy for software GL here, which is why the ladder starts at Q2 (decision below). On a phone GPU, Q3 is a few hundred thousand fragments of a 4-octave fbm, which is light. That is not measured.

## Review fix 1: moods at real size

A mood now reads from posture and silhouette, not only the eyes. In `MOODS`:

| Mood | Posture |
|---|---|
| Rest | still: breath at 45%, nothing else moves |
| Listen | leans 9° toward the speaker and grows 10%; eyes taller; glow rises with the voice |
| Think | shrinks to 93% and turns slowly (±7° over 2.8 s); eyes small and up-left |
| Speak | the body pulses up to 9% with its own words (fast attack); eyes narrow on each word |
| Wait | sinks 2 px and leans back 2° |
| Attend | leans 3° toward the opened card |

There is no bounce for show; everything eases.

The mood row (Fener at ×0.8 and ×0.62) is on the sheet. My read: listen and think read at both sizes. Speak vs rest reads in motion (the pulse) but is close in a still frame at 33 px; the glow halo is the only still cue there.

## Review fix 2: demo data

The five-thing turn now lands in three places:
- "algoritma ödevini bu gece bitirmem lazım" → due today;
- "kumandanın pili" → the Ev group;
- Çöp → Ev;
- Annemi ara → today;
- Saç kestir with "Acelesi yok" → Bekleyenler.

The Ev stack still opens during the tour.

## Feeling first: Düz's background

*Someone left a lamp on for you in a quiet room.* It is calm, warm and attentive, and it never asks for anything.

**What it means:**
- The empty top is where the lamp is. Its place and warmth follow the hour: morning cool and high on the left, afternoon warm on the right, night lower and dimmer.
- It lights a real wall. A fine plaster texture (2–6 css px features) shows only where the light falls, as material does; dark areas stay plain. Static device-pixel grain sits over it. A blur is never the background.

**What it answers:**
- **Speaking:** the light leans toward your words and swells gently with your voice level.
- **Thinking:** time eases to ×0.08 and the pool narrows; the room holds its breath.
- **An opened thing:** the room dims around it.
- **Scrolling:** the light stays with the top of the page.
- **Contacts**, each at the moment of contact, in the thing's colour:
  - done: one ring;
  - dropped: a short, faint, desaturated ring;
  - a whole work: two rings;
  - the end of a placing: one wide, slow breath of light.
- **The bot:** it carries a faint light that follows the rig's glow.

## The engine (`core.js`: `GL_PRELUDE`, `makeEngine`, quality ladder; THEME_API §4)

- **Shader:** one WebGL1 canvas per instance. A theme provides `vec3 shade()`, and core prepends the prelude.
  - Helpers: `uv`/`pos`/`px` with a top-left origin, `hash`, `noise`, `fbm`.
  - Uniforms, per SYSTEMS §4: scene weights smoothed 400 ms; listen, level and think; scroll and its speed; bot position, velocity and glow; pointer; day and night; ink and palette; 8 impulses with colours; quality, seed and calm.
  - `u_time` is already slowed: think ×0.08 over 600 ms, calm ×0.6, night ×0.8.
- **Impulse ring:** 8 slots, oldest replaced, a 4 s life, from `settle` (by kind), `land`, `spread`, `gather`, `pop` and `highlight`, with colours.
- **2D fallback:** used if WebGL fails, if the context is lost, or if forced. It calls the theme's `paint2d(g, u)` on a ½-resolution canvas; without one, core draws ink and one soft light. Düz ships a matching `paint2d`.
- **Grain:** core's, static. A 64 px blue-ish noise tile shown at 1 device px (`background-size: 64/dpr`) over the light, from tokens `grain` and `grain-tint`.
- **Quality ladder:**
  - Q3 = 0.75× dpr; Q2 = 0.5×; Q1 = 0.5× at 30 fps; Q0 = a still frame on events.
  - Steps down when the median frame is over 18 ms; up after 10 s under 12 ms; at most one step per 3 s.
  - **Motion priority:** while any spring runs, the background drops one level (not below Q1).
  - **Calm deepening:** after 20 s without a touch or an event, the background runs at 30 fps and its time at ×0.6.
  - Paused when hidden or off-screen.
  - `ctx.quality` and `data-quality` are real.
  - **The rig joins it:** at Q1 the breath runs at 30 fps; at Q0 it holds a still pose.
  - Shell test control "Işık": oto → Q3 → Q2 → Q1 → Q0 → 2D (`app.setQuality`).
- **Still frames** (Q0 and reduced motion) snap the smoothed state to its target, so the still shows the real state.
- **Event bus:** `ctx.on(type, fn)`. New events: `word`, `highlight`, `level` and `quality`.
- **Legacy path:** a theme with `background.create` keeps its own canvas.

### API gaps from round 2, closed through the engine

- **Gap 2 (scroll):** `u.scroll`, `scrollV` and `scrollMax`, plus the `scroll` event.
- **Gap 8 (WebGL on the canvas):** core never takes a context on `layer.canvas`. It is a fresh canvas at every theme switch.
- **Gap 9 (word, highlight, bot position):** the `word`, `highlight` and `bot` events, plus `u.bot`.
- **Gap 10 (settle element and colour):** `settle {el, color, kind}` at contact, carried into impulse colours.

## Decisions

- **Start at Q2, not Q3.** A weak device then never sees a janky first second; a strong one steps up after 10 s.
- **Grain is a DOM layer, not a shader pass.** It is static at device px, costs nothing per frame, and is the same for the 2D fallback.
- **Software-GL driver notices are counted separately** in `shoot.js`, because they come from screenshot readback.
- **The listening swell was toned down** (+50% light, +10% radius) after the reduced-motion still looked washed out.

## Changes to shared contracts

- `THEME_API.md`:
  - §4 is rewritten: 4a the engine (fragment, paint2d, prelude, uniforms, impulse kinds, grain, ladder), 4b the legacy hooks, 4c the event table.
  - §1 adds the background form and root attributes `data-quality` and `data-bg`.
  - §2 adds the `grain` and `grain-tint` tokens.
  - §6 adds `ctx.on` and the real `ctx.quality`.
- `theme-base.js`: Düz is ported to `fragment` + `paint2d`; it adds grain tokens and updated notes.
- `shell.html`: adds the "Işık" control and updated Turkish notes.

## Not done

- The 2D fallback has no plaster texture; it is lamp and rings only.
- The `offline` and late-night looks are untested, because the fake clock is fixed at 14:20.
- The bot's light only appears where `u_bot` is; there is no shadow of the rows on the wall.
- No real-device numbers.

## Weakest part (my honest read)

Q3 cannot be judged here: 50 ms frames in software GL, and nothing measured on a phone GPU. The design depends on the ladder to protect it, and the ladder has only been exercised by forcing it. Second weakest: the plaster texture is so quiet at Q2's half resolution that, in still frames, the wall reads as a smooth gradient. Its "real material" only shows clearly at Q3 and in motion.

## Notes for the next pass

- The engine keeps all its per-frame state in `st`.
- Impulse kinds are in `OLI.IMP_KIND`.
- `OLI.perf = []` times each draw (GPU work is included via `gl.finish`).
- The rig's 30 fps and frozen modes go through `rig.quality(q)`, called by `requality()`.
