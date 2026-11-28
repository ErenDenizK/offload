# İskelet — the shared systems (track B, round 3)

Proposal by track B, for the lead to merge before core pass 2 (track D).
Text only. Every system below is style-independent: core owns the
mechanism, a theme supplies **parameters** (numbers within clamps) and
**character** (a skin, a shader, a timbre). Each system names its SwiftUI
equivalent so the browser stays a sketchbook for the iOS 26 app.

The judge: relief. Tension → release → order → relief. At the end of a
flow the space opens, motion slows, sound gets lower and sparser
(`design_brief.md` §3). "Hiçbir şey kesintili olmamalı, her şey doğal
hissettirmeli." Sound, motion and haptics are first-class (DL §7).

One principle runs through all four systems:

> **State is committed at once; presentation catches up.** A tap changes
> the model immediately. Motion, sound, light and the bot only show that
> change. So nothing ever has to block input, and every motion can be
> retargeted mid-flight.

---

## 1. Motion system

### Diverge
- **A. Duration + curve tokens, imperative hooks (today).** Simple, but
  every theme re-implements interruption, and a retarget restarts with a
  velocity jump.
- **B. One spring runtime with per-property channels.** Each animated
  value keeps (value, velocity, target); a new target keeps the velocity.
  This is exactly how SwiftUI springs behave.
- **C. Baked springs as CSS `linear()` easings on WAAPI.** Cheap and
  declarative, but a mid-flight retarget still loses velocity.

**Merge:** B for everything that moves in space or size (rows, cards,
stack children, the bot, carried things). C only for fire-and-forget
opacity/blur of words and fades, where retargeting does not matter.

### What today's hook list gets wrong
1. **The busy flags drop input.** `if (S.busy) return` appears in
   `openThing`, `openStage` and past opening: a tap during a motion is
   lost. That is "ignore", not "interruptible". SPEC promises the latter.
2. **Hooks mix what and how.** To change the character of `settle` a
   theme must rewrite the whole animation, including the interruption
   code. Four themes wrote four copies of "read the current transform,
   cancel, animate from there".
3. **No springs.** Duration+bezier cannot keep velocity, so reversing a
   half-open stack visibly stops and restarts. `e-spring` is a bezier
   overshoot, not a spring.
4. **Choreography is `setTimeout`.** Sequencing uses `W(ms)` and
   hard-coded staggers (26 ms, 42 ms per word). Nothing encodes "the
   effect starts when the cause arrives"; timings drift when a theme
   changes durations.
5. **`travel` with `o.fade`** makes a thing fade into a closed stack. A
   fade is forbidden ("never a fade"); it should shrink into the title.
6. **No contact moment.** Background `settle` fires at the start of the
   motion, so the ripple comes before the weight lands. Sound and
   haptics, when added, would have nowhere to sync.
7. **Reduced motion is inconsistent.** Some hooks skip children entirely
   (`spread` returns at once), others cross-fade; the order of events is
   not guaranteed.
8. **No press state.** The finger gets no answer on touch-down; the first
   visible response is the result.
9. **The bot gets one-shots as state strings** and must "return to the
   last persistent state yourself"; it never learns its own velocity, so
   lean and squash cannot follow the real motion.

### The vocabulary
Parametrised as SwiftUI's `Spring(duration:bounce:)`. Runtime: mass 1,
stiffness `k = (2π / duration)²`, damping `c = 4π(1 − bounce) / duration`
(bounce ≥ 0). Integrate with fixed sub-steps of 1/240 s. A channel is at
rest when |x − target| < 0.5 px (0.002 for opacity and scale) and
|v| < 2 units/s. `progress` = 1 − |x − target| / |x₀ − target|, clamped.

| Motion | Used by | Default (duration s, bounce) | Theme range | Reduced equivalent |
|---|---|---|---|---|
| `press` | every tappable on pointer-down: scale .975, up: back | .18, 0 | .14–.24, 0–.1 | brightness +4 %, no scale |
| `quick` | mark fill, count tick, menu part chosen, shape line | .24, 0 | .18–.36, 0–.15 | 160 ms opacity |
| `settle` | row → done/dropped form (height + mark) | .36, .08 | .26–.48, 0–.2 | instant swap, 200 ms cross-fade |
| `pop` | card grows from the row / shrinks back | .38, .06 (close .30, 0) | .26–.48, 0–.15 | 220 ms opacity at final place |
| `stack` | spread / gather body height and children | .42, .04 | .28–.52, 0–.12 | instant height, children 200 ms opacity |
| `travel` | the bot between places | .62, .12 | .50–.80, 0–.3 | fade out 120 ms at `from`, in 160 ms at `to` |
| `carry` | a thing riding with the bot | follower, .20, 0, targeting the bot | .14–.28 | hidden while carried |
| `land` | a thing leaving the bot to its slot | .40, .15 | .30–.52, 0–.25 | 200 ms opacity at slot |
| `menu` | menu height, step forward / back | .30, 0 | .24–.40, 0–.1 | instant height, 160 ms opacity |
| `scene` | home/pop ↔ stage | .48, 0 | .36–.60, 0 | 240 ms cross-fade |
| `scroll` | bot-led scroll of the home or the pop | .70, 0 | .55–.85, 0 | jump, then the target row brightens 300 ms |
| `word` (curve, not spring) | a lyric or bot word | 240 ms, y .3em→0, blur 4→0 px, `e-enter` | 160–320 ms | 160 ms opacity |

Ambient loops are a separate class, not springs: **breath** (bot and
light), period 5.5 s idle, 2.4 s listening, 8 s late night; driven by a
two-octave value noise, not a sine, so it never ticks like a metronome.
Reduced motion stops loops and keeps a still pose.

Every channel set lives on a named property list: `x y sx sy o h r blur`.
Core composes `transform: translate(x,y) scale(sx,sy)` and writes `height`
only for `settle`, `stack`, `menu` (one container per motion, never per
row).

### Interruption
- `ctx.to(el, {x, y, sx, o, h…}, 'stack')` → a promise resolving
  `{done: true}` at rest or `{done: false}` when retargeted. It never
  rejects.
- Calling `to` on a channel in flight keeps its value and velocity and
  aims at the new target. Spread mid-gather simply reverses.
- The busy flags go. Each user intent bumps `S.gen`; the new intent's
  targets replace the old ones. Steps of the old choreography that have
  not started are dropped if decorative, or **collapsed** if they show a
  state change the user has not yet seen (see below).
- Hit-testing follows the presentation: the DOM is where it is drawn, so
  a tap on a moving row hits the row.

### Choreography: the cause always leads
A small sequencer, `ctx.seq()`, with three relations:
- `after(a)` — starts when `a` rests;
- `cue(a, p)` — starts when `a` reaches progress `p`;
- `stagger(items, 28ms, cap 168ms, order)` — order is **distance from the
  cause**, nearest first; gather runs farthest-first so the nearest item
  enters the title last, under the finger.

Rules every sequence obeys:
1. **The finger or the bot leads.** The effect never starts before its
   cause: `land` is `cue(travel, .72)`; a stack the bot opens is
   `cue(travel, .6)`; the bot's line in a pop is `cue(pop, .65)`.
2. **Contact moments.** Each motion names one instant where weight
   "touches": `settle` at the mark-fill peak (≈ 110 ms), `land` at the
   first crossing of its target, `gather` when the last child enters the
   title, `travel` at the first crossing. Background impulses, sound and
   haptics fire on contact, never on start.
3. **Collapse, don't wait.** If the user taps while the bot is still
   placing understood things, the user's pop opens at once; the remaining
   things leave the bot together in one stagger (≤ 400 ms total) to their
   slots, and the bot then comes beside the opened thing. The cause stays
   visible; nobody waits.
4. **Relief tail.** The last motion of a flow (last land, stage close)
   uses its spring at ×1.15 duration and bounce − .04: the end slows.

### Reduced motion
Same events, same order, same contact moments, same sounds and haptics.
Positions jump; opacities cross-fade with the reduced durations above.
`cue` relations collapse to `after`. Light may still brighten with voice
level (luminance, not displacement).

### How a theme re-tunes it
```
motion: {
  springs: { settle: {duration: .40, bounce: .12}, travel: {duration: .7, bounce: .2} },
  character: { lean: .6, squash: .4, arc: .5, wordBlur: 1, stagger: 1 }
}
```
- `springs`: any subset, clamped to the ranges above.
- `character` (all 0–1, default .5): `lean` (bot tilt into velocity, max
  10°), `squash` (bot stretch along velocity, max 8 %), `arc` (travel path
  bows perpendicular by up to 8 % of the distance, max 40 px), `wordBlur`,
  `stagger` (×0.5–1.5 of the 28 ms step).
- The old hooks stay as an override (see §5); a theme that only wants a
  different feel never writes a hook again.

SwiftUI: `withAnimation(.spring(duration:bounce:))` per named motion,
`matchedGeometryEffect` for pop/land, `PhaseAnimator`/`KeyframeAnimator`
for one-shots; springs retarget with velocity natively. The table above is
the shared `Motion` enum.

---

## 2. Sound system

### Diverge
- **A. Silent web, haptics only on device.** Safe, but it never tests
  whether sound earns its place.
- **B. A small tonal voice for every action.** Chatty; tones read as
  praise; rejected.
- **C. Material contact sounds (noise + body), almost no pitch, one
  tonal signature for "held".** Nearly nothing, physical, reward as
  weight.

**Merge:** C.

### The moments
Earn a sound (fired at the contact moment):

| Moment | Sound (WebAudio recipe) | Peak | Haptic (device) |
|---|---|---|---|
| **Bitti** on a small thing or a share | "tık": white noise 8 ms, band-pass 1.9 kHz Q 1.1, attack 1 ms, exp decay 35 ms; plus a sine 170 Hz, attack 2 ms, decay 60 ms, at −8 dB under the noise | −32 dBFS | transient, intensity .55, sharpness .25 (`.impact(flexibility: .soft, intensity: .55)`) |
| **A whole work ends** (last step, "Hepsi bitti") | the "tık", then after 90 ms two sines at 220 and 330 Hz (a fifth), attack 30 ms, release 650 ms, low-pass 1.4 kHz | −34 dBFS | two soft transients, .55 then .3, 90 ms apart |
| **Bırak** | "nefes": pink noise 140 ms, band-pass sweeping 900 → 320 Hz, attack 20 ms, release 110 ms. No body, no pitch, so it can never be mistaken for done | −36 dBFS | transient .3, sharpness .1 |
| **Listening opens** (tap on the bot) | "kulak": sine glide 520 → 660 Hz over 140 ms with low-passed noise at −12 dB under it, release 120 ms. The microphone opens 80 ms after it ends | −36 dBFS | transient .45, sharpness .4 |
| **Held** (the last understood thing has landed) | the signature: sines 392 → 294 Hz (a falling fourth, relief goes down), each note attack 40 ms, release 900 ms, a triangle at −18 dB for warmth, low-pass 1.2 kHz | −32 dBFS | one soft transient .6 at the last land |

Get **no sound**: pop open/close, stack spread/gather, menu steps and
choices (the result sounds if it is a done), "Bugün değil" (its travel
says it), each single land before the last, words, highlight, thinking,
"Geri aç", errors and offline (the bot's look carries them; an alarm
sound is guilt). Haptic only: spread/gather `.selection`; each land before
the last a transient .25; "Bugün değil" `.selection`.

### Rules
- **Never with speech.** No sound while the microphone is open or the bot
  speaks (later TTS), and none within 120 ms of opening the mic. Sounds
  queued in that window are dropped, not delayed. (A sound into an open
  mic also corrupts recognition.)
- **Loudness:** every sound peaks at −32 ± 4 dBFS; master gain .7 by
  default. Late night (§3): −6 dB, and "Held" becomes a single "tık".
- **Sparsity:** one sound in flight at a time; a new one ducks the old by
  −9 dB over 30 ms. The same sound at most once per 250 ms (closing three
  marks fast gives three haptics but sounds 1, then quieter).
- **No sameness:** each play varies pitch ±3 % and level ±1.5 dB, so the
  20th "tık" is not mechanical.
- **Master off:** settings rows "Sesler" and "Titreşim", separate, both on
  by default. On device the session is `.ambient`, so the silent switch
  mutes sound and it mixes with music. In the sketch the switch is a test
  control outside the phone.
- WebAudio needs a gesture: the first tap resumes the `AudioContext`.

### Theme timbre
```
sound: { body: 1.0, bright: 1.0, air: 1.0, decay: 1.0, held: [1, .75] }
```
`body` scales the body sine (0.7–1.3), `bright` the filter centres
(0.7–1.4), `air` the noise share (0.5–1.5), `decay` all releases
(0.8–1.4), `held` the two note ratios (each 0.6–1.0 of 392 Hz). A theme
cannot add moments, remove moments, or raise the level.

Device later: the same recipes as `AVAudioSourceNode` synthesis, or
rendered once at build time to tiny files from the same parameters;
haptics as `CHHapticPattern` transients with the intensity/sharpness
listed.

---

## 3. The bot as a system

### Diverge
- **A. Theme-owned bot (today).** Five themes, five creatures; no shared
  behaviour; customisation impossible.
- **B. One fixed character, themes recolour.** Recognisable, but material
  and light cannot follow the visual language.
- **C. Core-owned rig + state machine, theme-owned skin.** One creature,
  many coats.

**Merge:** C. Core computes **expression channels** every frame; the skin
only draws them.

### The model
Parameters (what makes a design):
- `form`: `pebble` · `drop` · `lantern` · `puff` · `ember` (silhouette
  family), plus `aspect` (0.85–1.2 width/height) and `round` (superellipse
  exponent 2–4, where it applies);
- `material`: `matte` · `soft` (soft sheen) · `glow` (light from within);
- `eyes`: `spacing` (.22–.36 of width), `height` (where on the face,
  .38–.55), `slant` at rest (0–12°), `length` (.10–.16 of width). Always
  two short rounded strokes. No mouth, ever;
- `light`: `rim` · `top` · `inner`, `glow` 0–1;
- `size`: 44–64 px (the existing `bot-size`);
- `colour`: one of the six tags or the theme's own; a second tone is
  derived (darker 18 % for eyes, lighter 12 % for highlight).

Channels (core writes them as `--b-*` custom properties on the host and
passes them to `draw`): `open` (eye openness 0–1.4), `gazeX` `gazeY`
(−1…1), `tilt` (eye slant offset, deg), `lean` (body deg), `sx` `sy`
(squash), `bob` (px), `glow` (0–1), `level` (voice 0–1), `scale`.

Fixed, so it stays one creature: two eye strokes and nothing else on the
face; one body, one colour family; it always floats (soft light or shadow
under it, never touching an edge); it leans into travel and nods as a
vertical squash; listening opens the eyes taller and turns it toward the
lyric; calm and slightly curious at rest; never cute-bounces for show.

The owner may customise (a later settings page "Botun", items "Şekli",
"Rengi"): **form** and **colour** only. Eyes, motion and personality stay
fixed. The theme decides material and light.

### State machine
Three layers, composed by core, so themes never manage returns:
1. **Mood** (persistent): `idle`, `attend` (beside an opened thing),
   `listen`, `think`, `speak`, `wait` (stage open, silent, reading),
   `sleep`, `offline`.
2. **Locomotion:** `still`, `travel` (velocity known), `carry` (a thing
   rides with it).
3. **Gesture** (one-shot, 250–420 ms, blended over the mood): `nod`,
   `settle`, `wake`, `notice`.

| Mood | Channels | Enters on | Leaves on |
|---|---|---|---|
| `idle` | open 1, glow .35, breath 5.5 s, gaze drifts every 2–6 s; blink every 3–7 s, double blink 15 % | home, nothing happening | any intent |
| `attend` | open 1.05, gaze at the opened card, glow .45 | pop opens (`cue(pop,.65)`) | pop closes → `idle` |
| `listen` | open 1.15 + .25·level, glow .45 + .45·level, lean 4° toward the lyric, breath 2.4 s | listening starts | silence 2 s → `wait`; tap → `think` |
| `wait` | open .95, gaze at the earlier exchanges, glow .3 | stage silent | speak/type → `listen`; close → `idle` |
| `think` | open .7, gaze up-left, tilt −4°, slow sway 1.6 s, glow pulses .3–.5 | finished speaking | understood → `speak` + `nod` |
| `speak` | gaze at its own line, open 1, glow follows its words' envelope | its line appears | line ends → previous mood |
| `sleep` | open .5 (never fully closed while the app is open), glow .2, breath 8 s | 60 s without touch, or late night idle | touch → `wake` gesture → `idle` |
| `offline` | eyes flat short dashes (open .4, tilt 0), sits 4 px lower, glow .15, no sway | no network or recognition fails | recovery → `notice` → previous mood |

Locomotion: during `travel` core passes velocity; `lean = character.lean ·
clamp(vx/900) · 10°`, `sx/sy` stretch along speed up to 8 % · squash, gaze
leads toward the destination 120 ms before departure. `carry` drops bob
to 0 and tilts the eyes toward the carried thing. At arrival: `settle`
gesture (a small squash 1.06/.94 and back on the `travel` spring).

Voice level: `getUserMedia` → `AnalyserNode`, RMS → dB, mapped −60…−20 dB
to 0–1, attack 40 ms, release 220 ms. In the sketch, a level envelope is
synthesised from the demo's words (rise per word, fall in gaps).

Late night: from 23:00 to 05:00 idle uses open .8, glow −30 %, breath 8 s,
ambient motion ×0.8; sound −6 dB. The bot never comments on the hour.

### Five designs (parameter sets)
1. **Çakıl** — `pebble`, aspect 1.14, round 2.6, `matte`, light `top`;
   eyes low and wide (height .52, spacing .34, slant 4°); sand; 56 px.
   A smooth river stone that has been held a lot; heavy, slow lean.
2. **Damla** — `drop` (rounded tip upward that trails 60 ms behind in
   travel as secondary motion), aspect .9, `soft`, light `rim`; eyes
   centred (height .5, spacing .26); sky; 52 px. Moves lightest of the
   five, tip sways after a stop.
3. **Fener** — `lantern`, a rounded square, round 3.4, aspect 1,
   `glow` from `inner`, glow .6; eyes high and close (height .42, spacing
   .24, slant 0°) as darker strokes against its own light; butter; 54 px.
   Warm, steady; light rises with the voice.
4. **Bulut** — `puff`, three soft lobes that breathe 0.4 s out of phase,
   aspect 1.2, `soft`, fuzzy 1.5 px edge, light `top`; eyes wide apart
   (spacing .36, slant 8°); lilac; 58 px. The most relaxed; good at night.
5. **Kor** — `ember`, a near-circle with no hard edge, `glow`, glow .8,
   light `inner`; eyes thin slits (length .1, open × .8); peach; 46 px,
   the smallest. Almost pure light; travel leaves a 120 ms afterglow.

### How themes skin it
A theme gives `bot: {params, skin}`. `params` picks the default design
(the owner's choice overrides form and colour). `skin` is either CSS that
reads `--b-open`, `--b-gaze-x`… on the core SVG (core draws the five forms
as SVG paths), or `create(host, ctx)` returning `{draw(ch, t), destroy}`
for a canvas/WebGL body. Core keeps calling the old `set(state, info)` for
the frozen themes. SwiftUI: channels are an `@Observable BotRig`; the skin
is a `View` drawing a `Shape` per form with `Canvas`/shader material.

---

## 4. Background and effects engine

### Diverge
- **A. Each theme owns its canvas (today).** Duplicate loops, the 2D
  context grabbed by core blocks WebGL (gap 8), no shared budget.
- **B. Core owns one WebGL canvas; a theme supplies a fragment shader and
  a 2D fallback.** One loop, one budget, uniforms instead of JS state;
  maps directly to SwiftUI `.colorEffect`/`.layerEffect` Metal shaders.
- **C. CSS gradients and DOM only.** Cheap, but no light that answers
  the voice; Eren asked for exactly that light (dictation 5).

**Merge:** B, with A kept as an escape hatch for the frozen themes.

### Layers
1. **Light pass** (theme shader) at reduced resolution (see ladder),
   upscaled with linear filtering: light is soft, so it can be.
2. **Grain pass** (core) at **device pixels**, full resolution, last:
   a 64×64 blue-noise tile at 1:1 device px, static, re-seeded only on a
   scene change; amount from token `grain` (0–.06), tint `grain-tint`.
   Grain at CSS px turns into 3×3 blocks on a 3× screen: "ne kadar
   yaklaşırsan o kadar yapay".
3. **2D fallback** when WebGL fails: the theme's `paint2d(g, u)` at
   ½ resolution, or core's default (ink + one soft radial light), plus the
   same grain from a pre-made canvas pattern.

### Event bus
`ctx.on(type, fn)` and the existing `event(type, data)`. All positions
in root px, colours as hex of the thing's tag.

| type | data |
|---|---|
| `scene` | `{from, to}` |
| `settle` | `{x, y, el, color, kind: done\|dropped\|share\|work\|unsettle}` at contact |
| `land` | `{x, y, el, color}` at contact |
| `spread` / `gather` | `{x, y, el, colors[]}` |
| `pop` | `{open, x, y, rect, color}` |
| `stage` · `listening` · `thinking` | `{open}` · `{on}` · `{on}` |
| `level` | `{v}` 0–1, 30 Hz while listening |
| `word` | `{x, y, i, block}` |
| `highlight` | `{rect, color}` |
| `scroll` | `{target: home\|pop\|stage, y, vy, max}` |
| `bot` | `{x, y, vx, vy, mood}` per frame while moving, else on change |
| `time` | `{hour, part: sabah\|gün\|akşam\|gece, night}` each minute |
| `quality` | `{level}` |

### Uniforms a theme shader receives
Core injects a prelude (portable helpers `hash`, `noise`, `fbm`, and
`px()` = fragment position in device px, **top-left origin**, as in Metal
and SwiftUI):

`u_res` (device px), `u_dpr`, `u_time` (s, already time-scaled: thinking
eases it to ×0.08 over 600 ms, late night ×0.8), `u_scene` (vec3 weights
home/pop/stage, smoothed 400 ms), `u_listen`, `u_level`, `u_think`,
`u_scroll` (home scroll / viewport height), `u_scrollV`, `u_bot` (vec2,
0–1), `u_botV`, `u_botGlow`, `u_pointer` (x, y, down), `u_day` (0–1 from
midnight), `u_night` (0–1, peaks 00–04), `u_ink`, `u_palette[6]`,
`u_imp[8]` (vec4: x, y, age s, kind) and `u_impColor[8]`, `u_quality`
(0–1), `u_seed`.

Impulses: `settle`, `land`, `spread`, `gather`, `pop`, `highlight` push
into an 8-slot ring (oldest replaced), expire at 4 s; the shader decides
what an impulse looks like (ripple, light, dimming). Portable subset:
GLSL ES 1.0, fixed-size loops only, no derivatives, no texture reads but
core's noise.

### Texture rules
- Texture lives in the background, in the bot's material, and on at most
  **one** live element class the theme names (`texture: 'mark'` or
  `'menu'`). Never on text, never on row fills, never the same texture on
  two surface levels.
- Fine and zoomed out: grain at 1 device px; any surface noise feature
  2–6 css px; background shapes large and soft. Nothing coarser.
- No fake glass: the blur behind a pop is real only because the light is
  real behind it.
- The top third is the background's: no impulse is dimmed there.

### Performance budget and quality ladder
Targets: UI motion 60 fps (16.7 ms), background ≤ 4 ms of it at Q3. Core
measures the median rAF interval over 2 s.

| Level | Light pass | Background rate | Impulses |
|---|---|---|---|
| Q3 | 0.75 × dpr (cap 2) | 60 | 8 |
| Q2 | 0.5 × dpr | 60 | 8 |
| Q1 | 0.5 × dpr | 30 (UI stays 60) | 4 |
| Q0 | still frame; redraw on event only | — | 0 |

Step down when the median exceeds 18 ms; step up after 10 s under 12 ms;
at most one step per 3 s. **Motion priority:** while a `stack`, `pop` or
`travel` spring runs, the background drops one level for its duration.
**Calm deepening:** after 20 s without input or events the background
goes to 30 fps and `u_time` slows ×0.6, which saves energy and is also
the relief. Pause when the page is hidden or the instance is off-screen
(IntersectionObserver). Reduced motion: Q0. Device: Low Power Mode caps
at Q1; thermal state `.serious` forces Q0. The sketch has a test control
(outside the phone) to force a level.

SwiftUI: `TimelineView(.animation)` + `Rectangle().colorEffect(
ShaderLibrary.light(...uniforms))`, the grain as a second `.colorEffect`;
the same prelude rewritten in Metal once.

---

## 5. API changes in `THEME_API.md`

All additive; the four frozen themes keep working unchanged.

1. **§1 Registration:** new optional keys `sound`, `notes` (owed from
   round 2, gap 4), and `texture`.
2. **§2 Tokens:** add `grain` (0–.06, default .025), `grain-tint`
   (colour). `d-*` stay; for a theme without `motion.springs` they set
   each spring's duration (bounce from the defaults table). `e-*` remain
   for `word` and fades only.
3. **§4 Background:** new form `background: {fragment, paint2d(g, u),
   uniforms(u, state)}`. `create(layer, ctx)` still works; core no longer
   takes a 2D context on `layer.canvas` for a theme with `create`
   (gap 8). `frame(t, dt, pointer, u)` gains `u` (the uniform snapshot:
   scroll, bot, level, day; gaps 2, 9). The event table grows to §4
   above; unknown types are already ignored by old themes. `settle` gains
   `el`, `color`, `kind` (gap 10) and fires at contact.
4. **§5 Bot:** new `bot: {params, skin}`; `create` may return
   `{draw(ch, t)}`; `ctx.botSize()` and `ch.pointer` (gap 5). `set` keeps
   being called with the old state names, mapped from the layers.
5. **§6 Motion:** new `motion.springs` and `motion.character`. Hooks
   become overrides; if a theme defines one, core calls it as today. New
   `ctx.to(el, props, name)`, `ctx.seq()`, `ctx.signal` (an
   `AbortSignal` aborted when the intent changes), `ctx.contact(type,
   data)` for a hook to announce its contact moment. Hooks keep the
   promise contract and never reject. `travel` with `kind: 'thing'`
   loses `fade`: the thing scales into the stack title (old themes still
   receive `o.fade = true` and may fade).
6. **§6 ctx:** add `ctx.quality`, `ctx.time` (`{hour, part, night}`).
7. **Root attributes:** `data-quality`, `data-daypart`, `data-bot-mood`
   (`data-bot-state` stays).
8. **New §9 Sound:** the timbre keys and their clamps.
9. Stack colours and `registerProperty` (gaps 1, 6) belong to core
   pass 1 (track C); this proposal assumes them.

---

## 6. Build order

1. **Motion runtime and choreography** (the biggest felt change: nothing
   jumps, taps are never dropped). Spring channels, `ctx.to`, `ctx.seq`
   with `cue`/stagger/contact, removal of the busy flags, collapse on
   interrupt, `press`, and the five main motions (settle, pop, stack,
   travel, land) in Düz. Verify: double-tap every control mid-motion in
   frames; no state breaks, no visible restart.
2. **The bot rig**: channels, the three-layer state machine, gaze,
   blinks, travel lean/squash, synthesised voice level, sleep/offline,
   the five designs drawn by core SVG, Düz skinned on it; plus the sound
   and haptic map (small, and it lands on the contact moments of step 1).
3. **Background engine**: one WebGL canvas, the prelude and uniforms,
   impulses, device-px grain pass, 2D fallback, the quality ladder and
   pauses; Düz's lamp light ported to a shader that answers `u_level` and
   `u_think`. Verify in software GL that Q0–Q3 switch and the four frozen
   themes still run on the legacy path.
