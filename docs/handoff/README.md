# Handoff to the native build

What has been designed in the browser and is not in the app yet, and what each needs before the Mac session can build it. One row per study. Kept by the cloud lead; updated when Eren rules.

State: READY (Eren approved; build it) · NEEDS HIS WORD (shown, no verdict yet) · IN DESIGN (a round is open) · WAITS (blocked by another row).

| Study | Sketch | State | What Eren said (ledger) | What the build needs |
|---|---|---|---|---|
| Worlds: stone | `sketches/worlds/round5.html` | BUILT, on the phone in developer Settings → Ortam (steps 1–5 of `docs/handoff/WORLDS.md`); waits for his test | Erik is good as it is; lamba is the fuller step; mücevher the far end after its plates were retuned (D70#1, T72); marks need calibrating (T72#1) | cloud half done: `design/worlds.json`, `Generated/Worlds.swift` (`World.world(_:fullness:)`, stone(0) = today, proven). App half in `docs/handoff/WORLDS.md` steps 1–2 |
| Worlds: water | same | BUILT, on the phone in developer Settings → Ortam (steps 1–5 of `docs/handoff/WORLDS.md`); waits for his test | ıslak cam is the pick in Lagün and Derin (D70#3–4); curved light liked, to be judged in use (D59#26) | cloud half done: plates and coral marks are in `World.water`; the curved light is `design/reference/assets/light_curved.glsl` (cost counted, not measured). App half in `docs/handoff/WORLDS.md` steps 3–4 |
| Worlds: wood | same | IN DESIGN | çam gölgesi and yosun good; the zeytinlik end must go (T72#2) | wait for the next round |
| World picker + fullness slider | same | NEEDS HIS WORD on the interaction | wants a true continuous passage (T72#3) | lives in Settings → Ortam and in onboarding |
| Bot presence (float, livelier eyes, clear shadow, a step lighter) | `sketches/bot_reactions/index.html` § Varlık | NEEDS HIS WORD | he raised the problem (T71); has not ruled on the proposal | rest rig changes in BotView; no size change |
| Bot on the stage | — | BUILT: 1.5× on the stage, on the phone (7c9cdd4); waits for his test | he said it may grow (T83#1) | nothing more |
| Bot reactions (coffee, laptop, magnifier, thinking cloud, listening, ferah, carry by pushing) | same | IN DESIGN (round 6 open: entrances/exits, the pour) | D79#1–5, D81#8–9 | a prop system in the rig; when each plays is not decided |
| Ordered things as joined blocks | `sketches/relations/index.html` | NEEDS HIS WORD (variant a, b or c) | direction is his own (D70#18) | core: `after: ThingID?`; agent tool `link`; row corners by neighbour |
| First run: birth, world, naming, voice, first thing | `sketches/flow/index.html` | NEEDS HIS WORD; skeleton-form pass owed (§59) | every animation crafted (T76#5) | after worlds and the bot presence exist natively |
| Empty home (page grows into the app) | same | NEEDS HIS WORD | asked for it (D64#14, T74#5) | home layout states for 0, 1, few things |
| Settings | `sketches/settings/skeleton.html` | structure READY; look IN DESIGN | all three picks approved (D81#1–2) | entry on the stage's resting bar; the stage becomes settings; six rows with sub-pages |
| App icon | `sketches/icon/index.html`, PNGs in `sketches/icon/export/` | direction READY; refinement open | rising from the bottom is very good (D81#6) | asset catalog icon (default, dark, tinted) + alternates per world |
| Sounds for onboarding and world change | `sketches/flow/index.html` (toggle) | NEEDS HIS WORD | asked what the lead thinks (T75#1) | Mac's sound report first (what of Tokens.Sound plays today) |

Rules that apply to every row: skeleton form first for any new surface (§59); nothing tilts, bends, appears or leaves toward the z-axis (§58); no hands; values come from tokens, native choices are named in `NativeChoices.swift`.
