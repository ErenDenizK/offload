# Native parity: the method

How the frozen skeleton (`design/reference/prototype_v13.html`) becomes the SwiftUI app with nothing lost in look,
feel or performance. Data: `design/tokens.json`. Spec: `docs/design_spec.md`. Why: `docs/port_dossier.md`.

## 1. What a port means here
1. The skeleton is a design reference built in web tech (HTML, CSS, JavaScript, WebGL). It does not run in the app.
2. The app is a native reimplementation in SwiftUI and Metal, built from the tokens and the spec.
3. Reused as data, unchanged: colours, type, spacing, radii, shadows (`tokens.json` → `Tokens.swift`).
4. Reused as data: the mark and leaf path data, the surface tile, the five sounds (`design/reference/assets/`).
5. Reused as maths: the light's shader (GLSL → Metal, line by line, design_spec §6) and every spring's parameters.
6. Reused as test data: the prototype's fake day (things, deadlines, the past) for the debug Gallery, generated as
   OffloadCore state by `design/fixtures.js` (§9).
7. Rewritten: every view, layout, gesture, motion driver, the stage, the bot rig, sound and haptic playback.
8. The goldens and frame data are the yardstick: a native surface is compared to them, not "looked at".
9. Where web and native must differ (text rasterising, blur maths, safe areas), §7 sets the tolerance.
10. Each surface is done when it passes parity here and Eren's hand on the phone.

## 2. How native: three options

| | (i) Web view around the prototype | (ii) SwiftUI + Metal (full native) | (iii) Hybrid: native shell, web surfaces |
|---|---|---|---|
| Springs, 120 Hz | WKWebView runs rAF at up to 120 Hz on ProMotion only with Safari's setting; JS springs on the main thread, frame drops under blur | system springs, `Spring(duration:bounce:)` identical maths, 120 Hz, interruptible | native parts native; web parts as (i); two motion systems meet at each seam |
| Haptics, scroll physics | no Core Haptics from JS (bridge needed); web scroll, not UIKit's | Core Haptics; native deceleration and rubber band | native where native |
| Blur, shader, battery | CSS backdrop-filter late on first use (owner's complaint); WebGL in a web view costs more GPU and energy | pre-warmed blur; Metal two-pass at 30 fps, measurable in Instruments | split cost, two compositors |
| Mic, speech, notifications | bridge to SpeechAnalyzer, notifications, Keychain through JS messages | direct (the slice already does this) | direct in the shell, bridged into web parts |
| App Store review | a site in a wrapper risks 4.2 "minimum functionality"; allowed with native features, but fragile | standard | standard |
| Maintenance | one code base for design and app, but the prototype was never written as product code (test seams, fake data, shell) | two code bases: prototype frozen as reference, app maintained | three: both plus the bridge |
| Time to a first phone build | days | weeks per surface (order in §5) | weeks, plus bridge work |
**Recommendation: (ii).** The feel the owner asks for (springs that keep velocity, 120 Hz, haptics at contact,
native scroll, a blur present from the first frame) is what a web view cannot give, and the slice is already native.
What would change it: a need to demo the whole flow on the phone this week (then (i) as a throwaway demo build, never
shipped), or a surface that keeps changing weekly (keep it in the prototype until it settles, port after).

## 3. Requirements by aspect (each with its check)

| Aspect | Acceptance criterion | Checked by |
|---|---|---|
| Visual | per region p95 ΔE00 ≤ 5, mean ≤ 2; whole frame p95 ≤ 6 (background excluded below) | `design/compare.py` |
| Layout | every manifest region within 1 pt of the golden (offset by phase correlation) | compare.py `offsetPt` |
| Type | SF Pro Rounded at the role sizes; line boxes within 0.5 pt; ≤ 2 sizes per row | Gallery text-role page + compare offsets |
| Colour management | every colour `Color(.sRGB,…)`; derived colours = `Tokens.derivedCheck` (±1/255) | unit test on device; `test_design.py` here |
| Motion | per tracked property, native curve within 2 % of span (or 1 pt) of the frame JSON at every sample; settle time ±1 frame | motion log vs `motion/*.json` (§4) |
| Interruption | a reversing tap at 25 / 50 / 75 % continues from the current value and velocity; no frame jumps > 2× the spring's peak step | motion log, rapid-tap script |
| Scroll, gesture | native ScrollView physics; strip drag: 6 pt slop, momentum × 0.18 s, snap per card on `stack`; no drag opens a card | UI test + log |
| Haptics, sound | the 7 haptic moments and 5 sounds fire at contact, none while the mic listens, one at a time | debug event log vs `tokens.json → haptics/sound` |
| Blur from frame 1 (owner) | for pop, overview, past, stage, question: first frame with surface progress p > 0 has scrim opacity ≥ p − 0.02 and blur radius at full value; also on the first open after launch | motion log (scrim opacity, blur radius per frame) |
| Bot layer and path (owner) | at rest: bot frame ∩ choices = ∅ and bot above the surface; every travel frame: bot frame ∩ text/choice glyph bounds = ∅ while drawn above; never ends below the menu | motion log with frames of bot, menu, text |
| Performance | 120 Hz: frame ≤ 8.3 ms p95 on home scroll, pop, group, stage; no hitch > 16.7 ms in a 10 s scroll | Instruments: Animation Hitches |
| Shader cost | light + composite ≤ 2.0 ms GPU per background frame at Q2 on iPhone 15; background at 30 fps | Metal System Trace |
| Energy | home idle 60 s: Energy Impact "Low"; background paused when hidden, Q0 with Low Power Mode | Energy Log / xctrace |
| Launch | cold launch to first home frame with data ≤ 400 ms (iPhone 15); first frame already has the light (no flash) | `xctrace --template "App Launch"` |
| Memory | ≤ 120 MB resident on home; no growth over 50 pop open/close cycles | Allocations / Leaks |
| Text input | keyboard never covers the lyric line; return sends; no keyboard mic used for dictation | UI test on 3 devices |
| Localisation | tr and en complete; layouts hold at +30 % string length (en / pseudo) with no clipping | Gallery with pseudo-locale |
| Dark only | `UIUserInterfaceStyle = Dark`; no light-mode asset | build setting check |
| Device sizes | 375, 390, 393, 402, 440 pt widths: no clip, header share of safe height | Gallery on 5 simulators |
| Reduced motion | positions jump, opacity cross-fades 0.2 s, same order and contact moments; light Q0 | toggle + motion log |
| Accessibility | Dynamic Type up to xxxLarge on rows without clipping (rows grow); VoiceOver labels as the prototype's aria | Accessibility Inspector |

## 4. The parity loop, per surface
1. Build the surface from `Tokens` only (no literal colour, size or duration in a view; lint: grep for `Color(red:`,
   `.padding(<number>)`, `duration:` outside `Generated/`). Spacing comes from `Tokens.Gap.<component>.<aToB>` (named
   by the two things it separates, measured on the rendered prototype, §10), the canvas from `Tokens.Layout.frame`.
2. The debug **Gallery** (debug builds only) renders the fixed data states of `design/reference/manifest.json` by
   id, in a 390 × 780 pt canvas with no safe area, light pinned to Q2 and the fixed "now" of `design/fixtures/clock.json`.
   The light is still and drawn at the state's `lightTime` from the manifest (seconds of the light's clock, `-lightTime <s>`;
   0 for every golden: uT = `Tokens.Background.lightT(0)` = 14, composite uT 0); the manifest's `light` also holds the
   listen, think and settle values drawn, so a stage state can be drawn at the same instant.
   Its data is loaded **through OffloadCore**: decode `design/fixtures/<fixture>.json` as `OffloadState`, apply the
   state's `ops` from `design/fixtures/states.json` with `Reducer.reduce(state, ops, now:)`, then set the view state
   the same entry names (open group, open work, pop target and menu path, strip position, scroll, stage phase, §9).
3. **Referans** screen in the Gallery: `prototype_v13.html` bundled in debug builds only, in a WKWebView at the same
   390 × 780 size beside or over the native surface; a switch for side by side / overlay and an opacity slider, and the
   same state picker. After load, evaluate `design/reference/state_driver.js` and call
   `await window.__offloadSetState(id)`: it runs capture.js's own steps for that id in the page (real time, same waits),
   hides the shell's tool strip so the phone area fills the view, pins the light to the golden's `lightTime`, and
   resolves with `{id, scene, pop, phase, quirks, scrollPinned, lightTime, light}` once settled. Load the page in **standards mode** as `design/lib.js` `wrap()` does
   (`"<!doctype html>…<body>" + file + "</body></html>"` via `loadHTMLString(_:baseURL:)` with the bundle folder): the
   file has no doctype, so `loadFileURL` renders it in quirks mode, where line boxes move rows by ~9 pt (`quirks: true`).
   Parity is judged in the hand, not only from screenshots.
4. Mac: `ios/scripts/capture_sim.sh` boots the simulator, launches `-gallery <id>` per state, waits for the Gallery's
   "settled" marker, saves `xcrun simctl io booted screenshot`. Captures stay **untracked** (`ios/.shots/`).
5. The Mac compares with its own dependency-free Swift port of compare.py, `ios/scripts/compare.swift` (no Pillow or
   NumPy on that machine; same alignment, ΔE00 per region and thresholds as `design/compare.py`, which stays the
   reference on Linux). Per port step, **one text report and one contact sheet are committed**
   (`design/reports/parity/<step>.md` and `<step>.jpg`); heat maps and raw shots are not.
6. Fix, repeat until every state of the surface passes; then Eren holds it.
Motion: in debug builds a `MotionProbe` logs, per display frame, the same properties as the frame JSON
(frame, corner radii, opacity, ground colour, pop progress p) for the tracked views; `design/compare_motion.py` (to
write, mirrors compare.py) resamples to the 16.667 ms grid from the trigger and reports the worst deviation per
property. The JSON is the reference: frames on disk are not needed for motion parity.

**Light time and determinism.** Before each still is taken, capture.js draws the light at a fixed time of its clock
(`LIGHT_TIME` = 0 s, or a state's own `lightTime`) through the theme's own seam: core.js's engine calls
`kil.background.passes.uniforms(st, u)` at every draw (uT = st.time × 1.12 + 14 in the light pass, st.time in the
composite), and `PIN_LIGHT` wraps it to draw `time` = lightTime while listen, think and the settle impulse stay live.
The manifest records per state `lightTime` and `light` {time, uT, uTComposite, uTf32, listen, think, settle}.
`design/lib.js` navigates to the build (a routed URL) instead of `page.setContent`, so the seeded `Math.random` and
the fake clock reach the page (with setContent the seed never ran and the bot's gaze differed per run). A state
captured twice gives identical pixels. Motions keep the moving light (their JSON is the reference, not the pixels).

**Golden format (choice).** Goldens are the phone area only, at deviceScaleFactor 2 (780 × 1560), stored as
lossless WebP (`design/pack.py` checks every pixel after writing): 50 states ≈ 19 MB. ×3 PNG was 67 MB, ×2 PNG 38 MB;
×2 loses nothing the diff measures (regions are judged in pt; compare.py scales the ×3 simulator shot to the golden).
`GOLDEN_DPR=3` re-captures at ×3 when a detail needs it. Raw motion frames (`design/reference/frames/`, ~230 MB)
are git-ignored; one contact sheet of 12 frames per motion and the per-frame JSON are committed. The Mac side needs
no frames: motion parity is JSON against the MotionProbe log. To re-make frames or goldens on the Mac, run
`design/capture.js` there; it needs Node 18+, Playwright with Chromium (`npm i -g playwright && npx playwright install
chromium`) and Python 3 with Pillow and NumPy (for `pack.py`, `compare.py`).

## 5. Porting order and definition of done
Home feeling first (§46): 1 tokens (`Tokens.swift`, colour test) → 2 header + day sentence → 3 strip + day bar →
4 rows and marks (+ leaf) → 5 light + surface (Metal) → 6 springs everywhere (day line, group, work) → 7 pop →
8 work open → 9 groups at 4 / 9 → 10 stage and highlight → 11 bot (as is) → 12 sounds/haptics map.

| Surface | Done when |
|---|---|
| Tokens | generated file compiles; derived colours pass on device; no literal styles in views |
| Header, day sentence | `home.light`, `home.full` regions pass; header y identical light/full; sentence change fades as spec §5.1 |
| Strip + day bar | `strip.*` goldens pass; one shared position; `strip.slide` curve within 2 %; drag never opens |
| Rows and marks | `row.*`, `share.closed` pass; 6 areas × 5 states drawn from path data; press squash |
| Light + surface | frame p95 ΔE ≤ 8 against goldens at the same uT (manifest `lightTime`, §7); 30 fps; GPU budget; no flash at launch |
| Day line | `dayline.open/close` per piece within 2 %; reversal mid-motion continuous |
| Pop | all `pop.*`, `menu.*` pass; `pop.open/close` curves; scrim tied to p; blur from frame 1; menu ≤ 450 ms |
| Work, groups | `work.*`, `group.*` goldens and curves; rows below follow live height; plates slide under |
| Stage | `stage.*` goldens; stage opacity on `scene` from any point; keyboard safe; tour ≤ 5.5 s |
| Bot | layer/path rule passes every frame; moods owned; sleep after 5 min |
Every surface: Eren's hand on the phone, Referans screen side by side.

## 6. Performance steps on the Mac (Instruments / xctrace)
1. `xcrun xctrace record --template "Animation Hitches" --device <iPhone> --launch -- Offload.app --time-limit 30s`
   while the UI test script scrolls home 10 s, opens/closes 10 pops, opens/closes a group and the stage 5 times.
2. `xcrun xctrace record --template "Metal System Trace"` on the home for 20 s: light pass and composite GPU time.
3. `xcrun xctrace record --template "App Launch"` ×5 cold launches; take the median to first frame.
4. `xcrun xctrace record --template "Allocations"` across 50 pop cycles; `Leaks` once.
5. Energy: Xcode Organizer energy or `--template "Power Profiler"` 60 s idle home and 60 s dictation.
6. Export with `xcrun xctrace export --input X.trace --toc` and keep the numbers in `design/reports/perf/<date>.md`.

## 7. Where web and native legitimately differ (accepted tolerance)

| Difference | Why | Tolerance |
|---|---|---|
| Text rasterising and the font | goldens use Inter (Linux), app uses SF Pro Rounded; different glyph widths, hinting | text regions judged by line-box offset ≤ 0.5 pt and width ≤ 4 %; colour ΔE ignored inside glyph bounds |
| Blur | CSS backdrop-filter Gaussian vs UIKit/SwiftUI blur kernel and saturation | blurred areas p95 ΔE ≤ 6; radius set by eye on the Referans overlay, recorded once |
| Shadows | CSS blur B vs SwiftUI radius ≈ B / 2; no spread in SwiftUI | shadow bands p95 ΔE ≤ 4; spread drawn as grown/shrunk shape |
| Light shader | GPU precision; dither | same uT (the golden's `lightTime`): frame p95 ΔE ≤ 8; moving: not diffed, judged in hand |
| Colour space | sRGB on P3 screens is exact when declared sRGB | ±1/255 |
| Frame rate | prototype 60 Hz, app 120 Hz | curves compared in time, not frames |
| Safe areas | prototype has none | Gallery canvas has none; device layouts judged by spec §2 rules |

## 8. For the lead: what comes next
Native builder, in order (all under `ios/Offload/Offload/`):
1. `Generated/Tokens.swift` (done; add to the target) and `Theme/Style.swift`: `style(for: state, area:)` from `Tokens.Derive`.
2. `Theme/Marks.swift` (path data → `Shape`, 5 states), `Theme/Leaf.swift`, `Theme/Plate.swift` (ground + lift layers).
3. `Background/LightView.swift` + `Background/Light.metal` (two passes, §6 of the spec) + `Assets.xcassets/SurfaceTile`.
   Every fixed number the light reads is `Tokens.Background` (swell, scale, speed, `lightT` / `compositeT`, `Time` for
   how the clock advances while listening, thinking, calm, `Listen`, `Think`, `Settle`, `Dispersion`, `Encoding`,
   `Passes`, `quality` + `QualityRules`, `Colors`, `Composite`, `Tile`, `uniformSource`); `LightConfig` can go.
4. `Motion/SpringChannel` use for pop p and strip position; `Motion/MotionProbe.swift` (debug).
5. `Home/` Header, DayLine, Strip (+ DayBar), Row, Group, Work; `Pop/` PopHost (shared element), Menu.
6. `Debug/Gallery.swift` (manifest states from `design/fixtures/` through OffloadCore) and `Debug/ReferenceView.swift`
   (WKWebView in standards mode + `state_driver.js`, overlay slider; debug only).
7. `Feedback/Haptics.swift`, `Feedback/Sounds.swift` (bundled WAVs). Then Stage, Bot.
Mac session runs: `xcodebuild` the app; `scripts/capture_sim.sh` on iPhone 16 / 16 Pro Max / SE; `scripts/compare.swift`;
the xctrace steps of §6; optionally `NODE_PATH=$(npm root -g) node design/capture.js` to re-make frames.

## 9. Fixtures: the fake day through the core
`NODE_PATH=$(npm root -g) node design/fixtures.js` evaluates the prototype's own data and model (core.js "fake data" and
"the model", in a sandbox; nothing retyped) and writes `design/fixtures/`:

| File | What |
|---|---|
| `day_light.json`, `day_full.json` | `OffloadState` v1 (the persisted format, `Model.swift`) of the light and full ("Dolu") day: things in the prototype's order and ids, the work with its shares, groups, waiting things, deadlines, fixed entries (`kind: fixed`, `.time`), the past as closed things (`closedOn`) |
| `day_empty.json` | the light day's fixed entries only: no thing (the prototype never had an empty day; `model([])` says "Bugün için bir şey kalmadı.") |
| `clock.json` | the "now": 2026-11-28 14:20, Saturday, Europe/Istanbul (the prototype's `NOW`, capture's fake clock) |
| `states.json` | per manifest id: `fixture`, `ops` (OffloadCore ops, `operations.schema.json`) that make that golden's data (a mark → `close`, Bırak → `drop`, the group fill → `add`, the deadline seam → `edit`), and `view`: scene, pop kind, `popTarget` (data-k), `menuPath`, `openGroups`, `openWork`, `dayOpen`, `stripPos`, `scroll` / `scrollTo`, `stagePhase`, bot, busy, quality |
| `display.json` | what the prototype shows that the core does not hold, per thing (below) |
| `prototype.json` | what the prototype's model says per fixture and state: things today, groups, deadlines, passed, undated, picks, the work's hours, fixed entries per day, the past |

`ios/OffloadCore/Tests/OffloadCoreTests/FixtureTests.swift` decodes every fixture with the core (round trip, and
`Reducer.settle` keeps it: the shares are a fixed point of the planner), checks things today, groups, the strip,
Bekleyenler, the work's hours and plan, fixed entries per day and the history against `prototype.json`, and applies
every state's ops (none rejected) and compares again. Five states differ by design (the stored pick, gap 1).
`design/test_design.py` fails when the fixtures or the driver are stale.

**Model gaps** (the core is not bent; each with the mapping used and a proposal):
1. *Undated thing kept in today* (`pick`: Staj maili, Pasaport): mapped to `pickedFor` today exactly where the
   prototype's model shows it as its own quiet row in today: on the light day Staj maili and Pasaport (Bekleyenler 2:
   Bisiklet, Diş); on the full day none (the prototype picks only on a light day, so all four sit in Bekleyenler).
   prototype.json `quietPicks`, `waitingStack`, `waitingTitles` hold what it shows. The core counts a picked thing as
   on you and weighs it; the prototype does not (its sentence: five, a light day): the test counts the fixture's quiet
   picks out of "today" and the weight. The prototype re-decides at every render, the core stores the pick: after the
   group fills (`group.*.4`, `group.*.9`, a full day) the prototype drops the picks back into Bekleyenler, and when the
   deadlines seam dates them (`strip.many`) it stops picking them; the core keeps pickedFor today (known differences
   in FixtureTests). Proposal: picks are re-made by the planner when the day is weighed (and cleared when a thing gets
   a deadline), not stored as a fixed day.
2. *Passed deadline with no day* (Burs formu, due "geçen pazar"): stored as `Deadline(2026-11-22)`, no time. The
   prototype counts it as today's ("Bugün beş şey sende"); `DayView.things` does not (4). The test adds it. Proposal:
   `DayView.things` includes open small things whose deadline passed and that have no day.
3. *Deadline written as a word* (`at: 'Pazar'`): no time; the word is in display.json `dueWord`. Native derives it
   from the date (weekday name), no core change.
4. *Effort done before today* (Dönem projesi 6 of 20 h; Fizik raporu 2 of 3 steps, per-step flags): the prototype has
   no days for it. Mapped: one closed share on 2026-11-27 (amount = done). Then `stepName(on: today)` is "Sonuç bölümünü
   yaz" as in the prototype. Per-step done flags are in display.json `steps`.
5. *A steps work with a day of its own* (Fizik raporu, `plan: 0`): in the core a work never gets a day; its share
   today comes from the deadline. When the deadline is cleared (`strip.none`), the core drops today's share, the
   prototype keeps it (3 vs 4 things today). Proposal: keep the core; the native `strip.none` golden differs by that row,
   or the Gallery keeps Fizik's deadline for that state.
6. *Areas*: the prototype's areas map 1:1 (okul school, resmi official, ev home, iş work, kendim myself, sosyal
   social). Fixed entries have no area: mapped to the core default `myself` (only the day line shows them, no mark).
   Past items carry only a colour; two are no area's slot (core.js's older palette): mapped sage → school,
   peach → myself (proposal; Eren may prefer otherwise).
7. *The bot's words* (`info.why`, `info.when`, `line`), "since" ("Perşembe'den beri"): display.json, not the core
   (OffloadKit produces them at run time). `info.what` → `Thing.note`.
8. *Pinned work* (`pin: true`): not stored; derive it as the prototype does (one hours work planned over three or more
   days, nearest deadline first).
9. *Ids of added things*: the group fill and the stage's turn add things; the prototype names them `x12_0` / `alg`, the
   core `n1…`. View keys for those (e.g. a pop on an added piece) go by title.
10. *Stage turn* (`stage.placing`, `stage.placed`): ops add the five things of the first scripted turn; the ask's
    answer is not modelled (`approx` in states.json); counts still agree.

## 10. Type and layout completeness (generated: `python3 design/completeness.py`)
Text roles are measured per element (`components.*.el`: tag, classes, ancestors), including the ones that exist only
in a state (closed row, overview, steps, sub-menu, stage: `extract.js STATE_PARTS`, reached by capture.js's steps).
Gaps between two things are measured on the rendered layout by `design/layout.js` and emitted as `Tokens.Gap`.

<!-- type:start -->
| Component | Type declarations found (size, weight, line height, tracking) | Emitted (Tokens.Text) | Justified, not emitted | Gaps |
|---|---|---|---|---|
| § root / other | 3 | 0 | 3 | 0 |
| §2 / §5.1 layers and header | 17 | 17 | 0 | 0 |
| §5.10 stage | 27 | 27 | 0 | 0 |
| §5.2 day line | 4 | 4 | 0 | 0 |
| §5.3 strip and bar | 7 | 7 | 0 | 0 |
| §5.4 rows and marks | 11 | 11 | 0 | 0 |
| §5.5 leaf | 15 | 15 | 0 | 0 |
| §5.6 groups | 8 | 8 | 0 | 0 |
| §5.7 work | 7 | 7 | 0 | 0 |
| §5.8 pop and menu | 33 | 28 | 5 | 0 |
| §5.9 overview, past | 7 | 7 | 0 | 0 |
| **all** | 139 | 131 | 8 | 0 |

| Layout | Found | Emitted | |
|---|---|---|---|
| Phone frame (Tokens.Layout.frame) | 1 | 1 | 390x780 |
| Named gaps (Tokens.Gap.<component>) | 36 | 36 | measured on the rendered page, CSS value where set (design/layout.js) |
| Small leaf type (Tokens.Leaf.smallBandText / smallDayText) | 2 | 2 | 7.5 / 14 pt |
<!-- type:end -->

The light's uniforms (`Tokens.Background`): every uniform the two passes declare, and what feeds it.

<!-- shader:start -->
| Shader | Uniforms found in the GLSL | Emitted (Tokens.Background.uniformSource → member) | Uniforms |
|---|---|---|---|
| light_pass.frag.glsl | 9 | 9 | uRes, uOrig, uSpan, uT, uSw, uSc, uListen, uThink, uSet |
| composite_pass.frag.glsl | 13 | 13 | uRes, uOrig, uSpan, uL, uTile, uT, uMat, uWarm, cTop, cMid, cDeep, cLight0, cGlow |
| LightConfig (LightView.swift) values | 8 | 8 | swell, scale, speed, timeOffset, Composite.defaultMaterial, Passes.lightRes, Passes.compositeScale, Passes.fpsCap |
<!-- shader:end -->

