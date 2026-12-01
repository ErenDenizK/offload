# Build log — Mac build session

Date: 2026-11-29. Machine: macOS 27.2.1, Xcode 27.2 (27B52), Swift 6.4.2.
Simulator: iPhone 18 Pro, iOS 27.2 (newest runtime installed; an iOS 26.5 runtime is also present).

## Packages

| Package | `swift build` | `swift test` |
|---|---|---|
| OffloadCore | ok | 41 tests passed, 0 failed |
| OffloadKit | ok | 58 tests passed, 0 failed |

(Counts are Swift Testing "tests"; parameterized cases are counted once.)

## App (`ios/Offload/Offload.xcodeproj`, scheme `Offload`)

    xcodebuild -project ios/Offload/Offload.xcodeproj -scheme Offload \
      -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.2' build

- The hand-written project opened and built on the **first try**: `BUILD SUCCEEDED`,
  0 errors, 0 Swift warnings (only the usual "no AppIntents.framework dependency" note).
- No fallback project was needed. **No source changes were made.**
- README "UNVERIFIED" items 1, 2, 4, 5, 6 are resolved by this build: the Speech module types and
  the audio tap compile under Swift 6, the pbxproj opens, the Info.plist keys took effect
  (dark appearance, permission strings shown), and the String Catalog keys resolve in both languages.
- Bundle id is still `com.example.offload`; it must change for a real device (see below).

## What was tried in the simulator

Screenshots are in `ios/.shots/` (git-ignored).

| Shot | Screen | Result |
|---|---|---|
| 01_home_en | Home, empty, English | ok |
| 02_stage_typing | Stage, typing | ok, keyboard opens focused |
| 03_stage_held_nokey | "Tamam" with no key | ok: words held, "I need a key… I'll place it once you add one" |
| 04_settings_en | Settings | ok: key field, Save/Test disabled with no key, engine picker, usage "0 calls", "1 waiting to be placed", erase |
| 05_home_tr | Home, Turkish (`-AppleLanguages (tr)`) | ok: "29 Kasım Pazar", "Bugün açık.", held line survived a relaunch |
| 06_mic_permission | Mic permission prompt | ok, app's purpose string shown |
| 07_speech_permission | Speech recognition prompt | shown; see note 2 |
| 08_stage_listening_tr | Stage, listening ("Dinliyorum") | ok, no crash |

## Notes for the lead

1. **Speech in the simulator**: after both permissions were allowed, the stage later showed
   "Konuşma tanıma şu an açılamadı. Şimdilik yazabilirsin." and fell back to typing, as designed.
   The simulator has no microphone input or on-device Turkish model here, so this is expected and says
   nothing about the phone.
2. **Speech permission text** (README UNVERIFIED 3): because the app asks for speech-recognition
   authorization, iOS shows its own generic text "Speech data from this app will be sent to Apple…"
   above the app's line "…with on-device speech recognition on this phone." This reads against the
   promise that audio stays on the phone. Whether SpeechAnalyzer needs that authorization at all is
   still open; worth deciding before Eren sees it.
3. Usage line shows "$0,00" with a comma in the English UI because the simulator region is Turkish;
   probably fine (locale formatting), mentioned only in case it was meant to follow the app language.
4. Test-tool artefact, not an app bug: when the simulator's text injection and the "Done" tap are sent
   back to back, the tap lands before all keystrokes arrive ("Cumaya ka" instead of the full sentence).
   With a normal pause the whole sentence is kept. No change made.

## Not tested here

- Real microphone and on-device Turkish speech (SpeechAnalyzer / dictation model): needs the phone.
- Any Claude call (no key on this Mac, by rule): placing, the bot line, undo, the date question,
  pops and thing rows on home, key "Test", offline queue retry after a key is saved.
- README UNVERIFIED 7 (the API accepting the schema) needs a real call with Eren's key.
- Haptics, sound, performance on device.

## Still failing

Nothing fails to build. First error text: none.

---

# Port, step 0 (PORT_BRIEF.md) — 2026-11-29

- `git pull --no-rebase` to 3671b9c. Packages on the Mac: OffloadCore 81/81 tests pass, OffloadKit 96/96 pass.
- `Generated/Tokens.swift` is already in the target: the project uses a file-system-synchronized group for
  `Offload/`, so every file under it compiles without a pbxproj change. Confirmed: Tokens.swift compiles.
- App builds for iPhone 18 Pro / iOS 27.2: `BUILD SUCCEEDED`, 0 errors, 0 Swift warnings. The new `StageView`
  (date question, proposal card) compiles as written; no source changes.
- Prompt resources are bundled: `Offload.app/OffloadKit_OffloadKit.bundle/Prompts/` holds `fast_system.txt`,
  `assistant_system.txt`, `assistant_tools.json`.

# Port, step 1 — partial (blocked on tokens)

Done (builds, 0 errors): `Theme/Style.swift` (`ThingState`, `style(for:area:)` from `Tokens.Derive` only;
`TextRole.apply` for the CSS line box), `Theme/SVGPath.swift` (SVG path data → `Path`: M L H V C Q A Z,
absolute and relative; `SVGShape` scales a viewBox into a frame). No literal colour, size or duration added.

Blocked: `Plate`, `Marks`, `Leaf` need values that are in `design/tokens.json` but not in the generated
`Tokens.swift`, and the brief forbids typing them. Asked the lead to generate:
1. `marks`: `shapePath` per area, the 5 states' element lists (paths, rects, circles, stroke widths, opacities),
   `viewBox`, `drawnSize`.
2. The mark gradients `mk-lo`, `mk-hi`, `mk-rim`, `mk-press` (stops, centre, radius / direction): they live only in
   the prototype's SVG defs, not in tokens.json.
3. The mark drop shadows (`.kil-mk-r`: 0 1 1 .55 + 0 3 3 .3; `.kil-mk-q`: 0 1 1 .35) and the press squash
   (1.08 × .84, +1 y, 110 ms).
4. `leaf`: size, radius, band height, `path`, `bandPath`, small variant, and its three shadow layers.
5. Plate layers per form: tint radial (90 × 70 at 26, 50 %), sheen linear (.035 → 0 at 60 %), the quiet row's
   1.25 inset hairline, and the done/dropped well ground `rgba(8,4,14,.17)`.

# Port, step 1 — done (after the lead's tokens, cff9545)

- `Theme/Plate.swift`: draws any `Tokens.Surfaces` part in CSS paint order (outer shadows clipped outside the box,
  ground, background layers bottom-first, inset shadows, border). Linear angles, radial size/extent/centre and CSS
  colour-stop fix-up follow the CSS rules; `cssFilters` maps drop-shadow / brightness / saturate / blur.
- `Theme/Marks.swift`: `MarkView(area:state:pressed:)` from `Tokens.Marks` (shape, state elements, gradients in
  objectBoundingBox units, drop-shadow recipe, press squash).
- `Theme/Leaf.swift`: `LeafView` from `Tokens.Leaf` + `Surfaces.leaf*` + `Text.leaf*`.
- Builds: 0 errors. No literal style values in these files.

Open items:
- The small leaf's type sizes (tokens.json `leaf.small.bandFont` 7.5, `dayFont` 14) are not in Tokens.swift
  (`Text.leafSmall` is the inherited 16): the small leaf uses the big leaf's roles until they are emitted.
- Mark radial gradients on a non-square bounding box: SVG draws an ellipse; native uses the mean side. Check in
  compare (marks are near square).

# Port, step 2 — Gallery, Referans, capture

- `Debug/Gallery.swift` (debug only): launch with `-gallery <manifest id>` (one state in a 390 × 780 canvas at the
  top-left, no safe area, status bar hidden, "settled" after 1 s) or `-gallery index` (list; each state also opens in
  Referans). A launch argument instead of an `offload://` URL: no Info.plist URL type needed; same effect for capture.
  Part sheets so far: `parts.marks` (6 areas × 5 states), `parts.leaves` (leaf, small leaf, strip-card plate).
- `Debug/ReferenceView.swift`: the prototype in a WKWebView at 390 × 780 over (opacity slider) or beside the native
  state. The prototype is copied into Debug builds only by a new build phase "Bundle reference (debug)"
  (removed from Release builds by the same phase).
- `ios/scripts/capture_sim.sh [-d device] [-o dir] [-b] [ids…]`: boots the newest runtime's device, installs,
  launches each id, screenshots to `ios/.shots/gallery/<id>.png`; prints the crop for compare.py (×3: 0,0,1170,2340).
- Looked at in the simulator: marks and leaves draw as the spec says (open with lo/hi/rim, pressed done with tick,
  quiet undated, dash, share with the bead). Note: the rim stroke of multi-circle shapes (ev, kendim) shows the inner
  circle arcs; the SVG strokes the same subpaths, so this is expected to match; check in compare.
- **compare.py cannot run here yet**: this Mac's python3 has neither Pillow nor NumPy. Installing them is an
  external install, which needs Eren's yes.
- Not yet: Referans cannot drive the prototype to a given state (it shows the prototype's default home); the
  state picker needs the capture.js setup steps run in the web view.

# Port, step 3a — header, rows (TEMP sample)

- `Home/Header.swift` (top room = Surfaces.headerTop share of the frame, date / sentence / sub with the measured
  gaps), `Home/Row.swift` (`RowModel` + `RowView`: forms open, passed, placed, quiet, done, dropped; plate, mark
  column, title, area word + facts, hour + leaf, well note; press scale), `Home/HomeGallery.swift` (Gallery states
  home.light (header only), row.open/done/waiting/dropped, each row at the manifest's measured rect;
  `reference_manifest.json` is bundled in debug builds by the same build phase).
- TEMP: `TempDay` in HomeGallery.swift, a hand-copied sample until the lead's fixtures land. To be replaced.
- One literal left by design: `PrototypeFrame.size` (390 × 780, tokens.json `frame`), not yet in Tokens.swift.
  The home gaps (10 / 8 / 12, hour → leaf 8) are named in `HomeSpace` from `Tokens.Space.scale`.
- Compare: `ios/reports/parity_step3a.md` + `.jpg`. Layout within 0.5 pt; the opaque row passes on colour except
  for text edges; see-through parts wait for the light (step 4).
- Not built: day line, strip + day bar (need the fixtures).

# Port, step 3 — home from the fixtures

- Gallery data now comes from `design/fixtures/` through OffloadCore (`Debug/Fixtures.swift`: decode `OffloadState`,
  `Reducer.reduce` the state's ops at `clock.json`'s now, view state from `states.json`). TempDay removed. The fixture
  files, `prototype.json` and `state_driver.js` are bundled in debug builds by the "Bundle reference (debug)" phase.
- `Home/HomeData.swift` composes the home from the core's views (`Views.deadlines/groups/waiting`,
  `DayView.things`, `Home.header/dayLine`); `HomeScreen`, `DayLineView` (closed), `StripView` (one shared position
  in a `SpringChannel`: drag with slop, rubber band, momentum, snap on `stack`; window piecewise-linear; bar
  scrolls; day taps slide), `WorkView` (closed), `GroupView` (closed pile).
- Gallery-only display samples, marked in code: the prototype's header sentence and sub (`prototype.json`; the app's
  own come from `Home.header`, whose voice differs: "Fizik lab raporu bu gece teslim." — header voice is an open
  taste question), and the picks (`picked`, until the core's `pickedFor`) with their "since" words (`display.json`).
- New catalog keys (tr + en): strip.label, strip.all, strip.none, strip.bar.today, due.days, due.passed,
  stack.waiting, section.ahead, date.header.format ("EEEE, d MMMM": the prototype's "Cumartesi, 28 Kasım").
- Captures are in Turkish (`-AppleLanguages (tr)` in capture_sim.sh).
- Report: `ios/reports/parity_step3.md` + `.jpg`. Layout matches by eye; the numbers wait for step 4 (see report).

# Port, step 4 — the light and the surface

- `Background/Light.metal`: Kil's light and composite passes ported line by line (top-left coordinates: ptOf
  uses uv as is; the textures are top-left too). `Background/LightView.swift`: MTKView, two render passes: light at
  0.5 × pt into RGBA8 (the 8-bit encode kept), composite at 1.5 px/pt (Q2 pinned, spec §10 #8) into bgra8Unorm
  on an sRGB layer; ≤ 30 fps; `still` draws one frame. Tile `Background/surface_tile_512.png` (copied from
  design/reference/assets) is loaded as raw data (no sRGB decode), sampled nearest/repeat.
- `LightConfig` holds uSw 1.12, uSc 0.95, uT = t × 1.12 + 14, uMat 1, light res 0.5, fps 30 from tokens.json
  `background`. They are not yet emitted to Tokens.swift (asked of the lead).
- Gallery: the light sits behind every state, still, at `-lightTime` (default 0).
- Layout fixes found with the light in: CSS half-leading (one line is now exactly `lineHeight` tall,
  `TextRole.apply`), the small leaf clipped twice, the Gallery column compressed into 780 pt (`fixedSize`), done /
  dropped things stay in today where they were (with "bitti" / "bıraktın"), capture script failures now reported
  (and zsh word splitting: pass ids as an array).
- Core v2 (`pickedFor`): picks = open, ungrouped, undated things with `pickedFor == today`; `DayView.things` takes
  `today:`. The Gallery's prototype-pick stand-in is removed.
- Report: `ios/reports/parity_step4.md` + `.jpg`.

# Review 1 fixes (lead, after steps 3–4)

1. Strip bleed: the cards run under the box's side padding and are clipped at the box, so the third card peeks at
   the edge; peek dim is CSS brightness (multiply), not SwiftUI's additive brightness.
2. Strip card titles wrap to two lines: the hour and area lines use the measured box height
   (`Surfaces.stripLeafHour`, 15.5) instead of the 18.9 role line box, which had squeezed the name to one line.
   `TextRoleModifier(lineHeight:)` takes a measured box; `TextRole.apply` allows negative half-leading.
3. "Hepsi" end card: name at the top, "<n in words> teslim" at the bottom (`strip.all.count`).
4. Bottom fade (`Surfaces.homeFade` mask, stops resolved against the screen height) and the still bot
   (`BotView` from `Tokens.Bot` at `Surfaces.bot`). The fade was first resolved against the column's 1201 pt: the
   fixed-scroll frame took its child's height; now `frame(minHeight: 0, maxHeight: .infinity)`.
5. Global offset [3, −2]: on every state with the lit header in view, never on the text-only day line region
   (`shape` at [0.5, 0]) and rows (burs [0, 0]). Cause: compare.py's global phase correlation locks onto the light's
   caustics, which are at a different time than the golden's. No layout nudge; re-check with the light time.
6. "Dün dört şey kapandı" from `Views.history` (yesterday's count spelled out, `home.closedYesterday`).

# Device fill (Eren, via lead) and step 5

- Gallery: the 390 × 780 canvas is centred horizontally, top at the screen top; capture_sim.sh writes the exact
  crop to `crop.txt`. `-gallery app.<id>`: the app's own home with a fixture on the whole device.
- The app's home (`Views/HomeView.swift`) now is the ported `HomeScreen` over the full-bleed `LightView`, header at
  35 % of the usable height, bot at the frame's distance from the bottom-right corner, the slice's controls and bot
  line in the bottom inset, pops still the slice's PopView (step 6 replaces it). Nothing assumes 390.
- `Motion/MotionProbe.swift` (debug): per-frame frames of tracked parts (`motionProbe(key)`), and `AnimatedHeight`
  (an Animatable height that is logged as it springs). `-gallery motion.strip.slide | motion.row.settle` runs the
  trigger at 1 s and writes `Documents/motion_<id>.json`. `ios/scripts/compare_motion.py` compares against the
  prototype's frame JSON (onset-aligned shape, latency reported separately).
- Report: `ios/reports/parity_step5.md` + `parity_step5.jpg` + `devices_step5.jpg`.

# Review 2 items (before step 6)

1. Strip spring vs the recording. With k and c fixed, the recording fits the documented `stack` spring within
   2.3 % of travel once its start conditions are matched: initial x velocity +140 pt/s (the prototype's channel was
   still moving away when `go(1)` came) and a 6 ms frame-phase delay. The Gallery motion run now starts with that
   velocity. The strip is driven by `Motion/SpringDriver.swift` (CADisplayLink, up to 120 Hz) instead of a sleep
   loop. Result: worst 5.0 pt (3.1 % of 162), no overshoot, settle 30 vs 32 frames. Native settles 2 frames
   earlier: analytic stepping at the display rate vs the browser's 60 Hz frames. compare_motion.py now aligns by the
   resting end and by the best time shift (reported as latency).
2. Strip peek on every width: card width = (track − 2 gaps − peek) / 2, peek = what the 390 frame leaves of the
   track after two cards (10 pt in the track, plus the box inset where the card runs on to the box edge). At 390 the
   card stays 152. No clamp yet: 375–440 pt widths give 144–177 pt cards.
3. Grain: the RGBA tile's alpha is speck-hue data (mean 4.6 / 255), and Apple's loaders premultiply, so the clay
   tooth (red) was zeroed and the surface looked smooth. The default floor (düz kil) reads only red, so the opaque
   tooth export `surface_tile_512_tooth.png` is used (red identical). Grain (high-pass std at the golden's ×2):
   native 2.7, golden 1.7. The browser blurs its 1.5 px/pt canvas onto ×2 while native goes onto ×3; judge in hand.
   Sand and velvet floors need g/b/a, so they will need an unpremultiplied decode.

# Step 6 — the pop (first pass)

- Light-time goldens (lead, cc4a1fc): the Gallery's `-lightTime` default 0 matches; `LightConfig` now reads
  `Tokens.Background` (swell, scale, lightT/compositeT, Span, Passes, Colors, Composite.defaultMaterial).
- `Pop/PopHost.swift`: `PopSourceKey` (every row, the share, strip cards report their frame in `popSpace`),
  `PopController` (source, thing, `p` on a `SpringDriver` with the `pop` spring; open, close on the same spring
  from wherever it is, pin for Gallery stills), `PopLayer` (scrim at opacity p, always in the hierarchy; the plate
  carries the head from the source frame to the card; talk = bot slot + sentence, then the menu and "ya da söyle",
  following the plate's y at opacity ramp(p, talkIn)), `MenuView` (one bubble: parts 48 tall, joins 3, outer 22 /
  inner 5, Surfaces.menuPart layers, the menu drop shadow), `PressStyle`.
- `Pop/HomeWithPop.swift`: the sharp home and a blurred copy crossfade on p (the blur exists from the first frame);
  the source's skin fades 1 − ramp(p, plateSkinFade); the resting bot fades while the pop owns it.
  `PopContent` from the core: head = the source's row form; sentence = `Home.facts` (note included); choices =
  `Home.choices` (Bitti / Bugün değil / Bırak, per the lead's ruling 7: no invented menu items). The app's
  HomeView uses it with outcomes sent through the kit's Session (`.choose(id, action)`, undo via Geri al).
- Measured, not tokens yet (asked of the lead): `PopMetrics.lift` (source → card at rest: 220.23 → 216, 4 pt) and
  `bottomRoom` (28 pt kept under "ya da söyle" when the column moves up).
- Not built: sub-menus (the core has no sub-choices for Bugün değil), the share's band inside the pop head, the
  bot's travel (parked), the ask line (assistant's words; the Gallery has no sample for it).

# Step 6 follow-ups (lead review 3)

- Sub-menus: `MenuView` keeps a path; a part with a sub-menu becomes the quiet head (Surfaces.menuHead, 40 tall,
  tap = back) and its options fade in at `Tokens.Motion.menuPartDelay(i)` (20 + 26 i ms; defined in
  Motion/SpringDriver.swift until emitted) on `quick`, height on `menu`. Gallery menus are TEMP (`TempMenus` in
  HomeGallery.swift, the goldens' labels, no outcomes) until the kit's typed menus land.
- Share band in the pop head (`PopHead`): the row unplated on the `popCard` plate, the `WorkBand` (shared with the
  closed work), and "6 saati bitti · bugün · Cuma 17:00 teslim" (catalog band.done / band.today / band.due).
- Light shift: not the light. Offsets (light-only region 0,0,390,260 / header text / whole frame), home.light:
  (−0.5, 0.5) / (10.0, −1.0) / (3.5, −2.0); same on home.full and strip.none. The 31 pt header sentence is
  narrower in SF Pro Rounded than in Inter, and that text pulls the global correlation.
- Numbers (pop card mean/p95, offset): thing 3.4/19.7 (0, −0.5); waiting, notToday, pickDay 2.8/15.6 (0, −0.5);
  share 5.0/40.8 (0, −0.5); less 5.0/40.8; whole 7.8/42.0. pop.share frame 5.2 / 27.6.

## State for the next context (2026-11-29, end of step 6)
- Port steps 0–6 are done; next: step 7 (work open/close with the segment → column morph and the share's corner
  morph; groups open/close with the plates sliding under), then report to the lead (one report, one sheet).
- Waiting on the lead: the kit's typed menus + sentence parts (replace TempMenus; draw the facts dim, the request
  strong), tokens for PopMetrics.lift / bottomRoom, menuPartDelay.
- Tools: `ios/scripts/capture_sim.sh` (pass ids as a zsh array; crop in crop.txt), `design/compare.py`,
  `ios/scripts/compare_motion.py` (Gallery `-gallery motion.<id>` writes Documents/motion_<id>.json).
- Token discipline (docs/work_system.md): Sonnet subagents for capture/compare runs and the reviewer, Haiku for
  catalog keys; one report per surface group; ask the lead once per step.

# Step 7 — work and groups open/close

- `WorkView(open:)`: closed backing (inset, band, leaf) or open backing (full width, workOpenBack, equal-width day
  columns 6–22 tall by share of the largest, labels "önce 6 · bugün 3 · Paz 4…" with the number in the title
  weight); the share under it takes `Surfaces.shareAttached` (top corners 8). The whole animates to its natural
  height on `stack` (AnimatedHeight, probed as `[data-k="pin:donem"]`).
- `GroupView(open:)`: title (tap toggles), pieces by the density rule in `GroupPieces` (≤ 3 full rows, 4–8 half,
  ≥ 9 squares for names that fit `pieceSquareTitle` width, then rows), body height on `stack` (probed).
- HomeScreen holds open work / groups (initial from the Gallery's view state; taps toggle with `stack`).
- `TextRole.uiFont`: weight changes inside a text use another role's font.
- To ask the lead: `Surfaces.work` / `workOpen` heights vs goldens; the closed group's plate gap below
  (~18 pt in the golden vs 8 natively); `GroupPieces.spreadScale` 0.94 and `menuPartDelay` 20 + 26 i as tokens.

## State for the next context (step 8 start)
- Done since step 7: closed groups keep the deepest back plate's depth below (`GroupView.plateDepth`, from
  Surfaces.group shadows); work opens with the label row's space at once and the rest on `stack` (the recording's
  first-frame step of 17.9 pt = labels 13.8 + gap 4): open 6.4 % / settle 26 = 26 frames, close 9.9 %.
- Step 8 plan: Feedback/Haptics.swift (Tokens.Haptic → CHHapticEngine transients, selection generator),
  Feedback/Sounds.swift (bundled design/reference/assets/sound_*.wav, AVAudioPlayer, ≥ 250 ms apart, never while the
  mic listens, −6 dB 23–05), wired to Bitti (tick), Bırak (drop), whole work (whole), bot tap (listen), end of
  placing (held). Stage: a pure `StageLook` view (phase, earlier lines, current words with caught ranges, bot line,
  heard rows, ask + menu, controls) over the blurred (9.6, saturate .9) and veiled home on the `scene` spring; the
  highlight ground as emitted (apricot for every area, lead ruling); Gallery stage.* states with TEMP texts from
  the goldens until fixtures carry stage samples. Then step 9: measure (pop with blur, strip fling, light at
  rest, memory, the two home copies), fix the worst, numbers here. Then the report with signing clicks.

# Step 8 — stage, highlight, haptics, sounds

- `Stage/StageLook.swift`: pure stage view (listen hint breathing, earlier 20 pt and current 30 pt lyric lines,
  caught words on the "Aydınlık zemin" via a `TextRenderer` (round ends, Tokens.Highlight em values; the ground as
  emitted, apricot for every area), bot line + heard rows, the ask with MenuView, keyboard/talk controls lit per
  phase). Over the home blurred 9.6 / saturate .9 and veiled (Surfaces.stageVeil). Content starts at the listen hint's
  measured y (234 of 780); the bot sits level with the current line.
- Gallery stage.listening / speaking / thinking / ask / heard / typing on TEMP words from the goldens (`TempStage`).
  Frame mean ΔE: listening 2.6, heard 2.9, typing 4.2, speaking 4.9, ask 6.2, thinking 7.2.
- The app's StageView still draws the slice's stage; moving it onto StageLook (the Session's phases → StageModel)
  is the next piece of step 8 once the stage fixtures exist.
- `Feedback/Feedback.swift`: Core Haptics transients from Tokens.Haptic, selection generator, the five bundled WAVs
  (AVAudioPlayer) with ≥ 250 ms between, ducking 9 dB, ±1.5 dB / ±3 % jitter, 23–05 −6 dB and held → tick, never while
  the mic listens (`micListening`). Wired: Bitti/Daha az → tick, Bırak → drop, Hepsi bitti → whole, moves → selection,
  group/work open → selection. Sound rules are a TEMP block (`SoundRules`) until emitted to Tokens.
- Kit menus and sentence parts are in (TEMP menus removed); new catalog keys for every ChoiceKind and Say (tr, en).
- Asks for the lead: stage fixtures (per stage.* id: lines, caught ranges, bot line, heard rows with place, ask
  choices, history), the heard rows' ring mark (not one of the five mark states), lyric text roles, the hint's
  breath range, sound rules as tokens.

# Step 9 — performance (iPhone 18 Pro simulator, 60 Hz display; device numbers still to take)

`-gallery perf.<scenario>` (Debug/PerfRun.swift): a display-link frame meter over a scripted run, memory = phys_footprint.

| scenario | frames | p50 ms | p95 ms | max ms | > 16.7 | > 33 | footprint MB |
|---|---|---|---|---|---|---|---|
| idle (light live, home at rest, 5 s) | 299 | 16.7 | 16.7 | 16.7 | 0 | 0 | 22.9 |
| strip (slide 0→2→0→2→0) | 216 | 16.7 | 16.7 | 33.3 | 1 | 0 | 23.2 |
| home drawn twice (the blur copy, no pop) | 305 | 16.7 | 16.7 | 16.7 | 0 | 0 | 31.6 |
| pop open/close ×5, before | 97 | 49.5 | 229.6 | 328.3 | 93 | 66 | 31.9 |
| pop open/close ×5, after | 236–279 | 16.7 | 92–141 | 193–224 | 53–64 | 31–42 | 28.3–29.1 |

- Worst found and fixed: the pop. Reading `p` in HomeWithPop's body rebuilt both home copies (Canvas plates and the
  16 pt blur) on every spring step. Now only `PFade` wrappers read p, the home copies take inputs that never change
  during a pop (the plate covers the source; the source's skin no longer fades), and the bot is drawn only in the sharp
  copy: a bot (whose Canvas has its own blur filter) inside the blurred copy put every frame back at ~45 ms.
- Left: about 3 frames over 33 ms at each open and close (content insertion: head, talk, menu plates with drop
  shadow). On the device, check with Instruments' Animation Hitches before deciding on a blurred snapshot at pop
  start instead of the live second copy. The two copies cost ~8.5 MB.
- Not measured here: 120 Hz, GPU time of the light pass (Metal System Trace needs a device), energy, launch time.

## Device install (Eren's iPhone)

- Eren picked his Personal Team; the project file still has `DEVELOPMENT_TEAM = ""` and `com.example.offload`, so the
  team and bundle id are passed on the command line (pbxproj untouched):
  `xcodebuild -project Offload.xcodeproj -scheme Offload -configuration Debug -destination 'id=<device udid>'
  DEVELOPMENT_TEAM=<team> PRODUCT_BUNDLE_IDENTIFIER=com.erendenizk.offload CODE_SIGN_STYLE=Automatic
  -allowProvisioningUpdates build`, then `xcrun devicectl device install app` and `device process launch`.
- Build succeeded, installed and launched on the iPhone (Debug). A free Personal Team profile expires after 7 days:
  rebuild to renew.

## Sample day on the device, no home dock

- Settings (Debug only) → "Geliştirici · Örnek gün yükle": Hafif / Dolu / Boş load design/fixtures day_light / day_full
  / day_empty into their own file (Application Support/sample_snapshot.json) with clock.json's "now" as the app's
  clock (moving on in real time). "Örneği kaldır" reloads his own snapshot untouched; "erase" with a sample loaded
  removes only the sample. A loaded sample comes back on relaunch. "Galeri ve Referans" opens the Gallery index.
- The home has no dock (goldens and prototype: the stage's controls show only on the stage). The giant mic/keyboard
  buttons were the slice's old dock: removed. The resting bot is the way in (tap → stage); long press → Settings
  (TEMP: the prototype has no Settings entry; asked of the lead). The bot's line is the botSay bubble above the bot.
- Checked on the simulator (402 pt): sample Dolu loads, pop opens with blur from the first frame and the bot beside
  the sentence (not behind choices), "Bitti" goes through the core with "Kapattım · Geri al", relaunch keeps the sample.

## Turkish speech on the phone (iPhone 17, iOS 27.2.1), AI requests, Settings entry

Device facts (`-speechDiag` on launch, read with `devicectl device process launch --console`):
- Microphone granted, speech recognition authorized. `SpeechTranscriber.isAvailable` true.
- `SpeechTranscriber.supportedLocale(equivalentTo: tr-TR)`: nil. `supportedLocales`: 45, no Turkish. `installedLocales`:
  9, no Turkish.
- `DictationTranscriber.supportedLocale(equivalentTo: tr-TR)`: tr_TR. `supportedLocales`: 54, including tr_TR.
  `installedLocales`: 2, including tr_TR. `AssetInventory.status(forModules:)` for it: `supported` (not `installed`).
  `AssetInventory.reservedLocales`: empty.
- Cause of "Bu telefonda Türkçe konuşma tanıma yok": the default engine (Apple Speech → SpeechTranscriber) has no
  Turkish, so `start` threw `.turkishUnsupported`. Fix: the engine tries SpeechTranscriber, then DictationTranscriber
  (tr_TR), then says plainly that on-device Turkish is missing and offers typing. When the asset status is not
  `installed`, it asks `AssetInventory.assetInstallationRequest(supporting:)` and shows "Türkçe tanıma indiriliyor…"
  while `downloadAndInstall()` runs. Errors now carry the system's own text (Settings → Tanılama "Last error").
- Not yet seen on the device: a live start with the fallback (`-speechTest` prints it). The phone was locked when I
  tried it.

AI requests: every request goes through `RecordingTransport`. It sets a hard deadline (the request's timeout + 5 s;
`URLRequest.timeoutInterval` is an idle timeout, not a total one) and records the last request: time, route, HTTP
status, the API's error type/message, duration and model id. Never headers or body. The key is stripped of all
whitespace when saved. Tanılama shows the key's shape (length, sk-ant- prefix, inner whitespace), never the key.
"Sına" adds the HTTP line. ios/OffloadKit/card.json (an untracked live eval run): 46/46 keyRejected at 198–397 ms,
which means the API refused that key.

Settings entry: a quiet gear at the top-right of the home (all builds), plus the long press on the bot. In Settings,
the key comes first, then the sample days and Tanılama (Debug).

Open questions:
- Settings entry. TEMP: gear top-right plus long press on the bot. The prototype has none; Eren decides.

## Overnight motion batch (2026-11-30)

The table is in ios/reports/motion_coverage.md (built / partial / missing, as on the device build). Built tonight:
- Press squash and a touch-down haptic on every tappable.
- Outcomes and Geri al re-lay the list on `settle`.
- The stage on StageLook: one bot travels rest ↔ stage; the lyric holds under the keyboard and the controls ride above it.
- Day line open form (parity 2.85), deadline overview (4.58), past days (passes, 1.64).
- The bot rig: blink, value-noise breath, gaze drift, moods.
- Reduce Motion (springs become fades) and Low Power Mode (the light holds still).
- Midnight rollover, finishing dictation when the app goes to the background, the slice's old pop view removed.
- Kit tests: 118/118.

Phone: this build is not on the phone. Wireless install failed (kAMDRemoteConnectError). A signed build with
`-allowProvisioningUpdates` hangs at signing while the Mac is unattended (probably a keychain or Apple ID prompt).
Unsigned, it compiles clean for iOS. Morning: Eren plugs the phone in by cable, at the Mac, and I install.

Perf (simulator): pop p50 16.7 ms. The pre-motion build measures the same tonight, so the simulator is simply busier
than at step 9. A live bot rig under or over the blur doubled the frame time on the simulator, so the rig holds still
while a pop or sheet is up (TEMP, measure on the phone).

Open questions (TEMP, asked of the lead):
- Stage bot scale .8 and line-mid, from the prototype's code.
- Stage menu text inset 22 and sheet top 78, measured on the goldens.
- Overview day-head gap 10, and the overview/past title role (display × .8).
- The touch-down haptic (selection).
- Settings entry: gear plus long press, for Eren to decide.

## 2026-11-30 — phone install, bot gestures, 120 Hz

- Installed on Eren's iPhone 17 by cable (`ios/scripts/install_phone.sh`, about 3 min clean).
- Bot gestures from the prototype rig: nod (Bırak), settled (Bitti, share, whole work, placing held), settle (arrival
  after travel). Under Reduce Motion no gesture. Nod delay 0 is a native choice (the prototype defines none).
- 120 Hz: the first device runs measured 60 Hz everywhere (p50 16.67 ms). The generated Info.plist ignores
  `INFOPLIST_KEY_CADisableMinimumFrameDurationOnPhone`, so `ios/Offload/Info.plist` now carries
  `CADisableMinimumFrameDurationOnPhone` and is merged (`INFOPLIST_FILE`). Present in the built plist.
- Device at 60 Hz (before the key): pop p50 16.67 / p95 16.67 / max 39.6–50 ms, 4–11 frames over 16.7 of ~420;
  live pop bot (`-popBotLive`) 7 over 16.7, 5 over 33, max 50 ms (about the same as still); idle and home2 clean;
  strip p95 25 ms (20 of 210 over); the governed light stayed at Q2 with no steps over 12 s.
- 120 Hz numbers wait: the phone auto-locks and `devicectl` cannot launch on a locked phone.
- Perf: new scenario `perf.light` (the governed light, its steps in the json); `QualityGovernor.steps` records each
  step (time, level, mean frame ms).

## 2026-11-30 — Eren's first live test: fixes

- Placing tour (prototype place/visit/endTour): see motion_coverage "Placing tour". Things on tomorrow are shown in Önümüzde > Yarın, which opens.
- "Yarın" could not be opened: the Önümüzde stacks had no tap action and no pieces (not the fade; the mask never takes hits). They open now; Waiting got its pieces too (it opened empty before).
- End room 96 pt (prototype `.o-end`, TEMP: no token) so the last entry scrolls clear of the fade and the bot.
- Say-only answer: checked with a canned "Duydum." — the stage shows the line, closes after the hold, the bot travels home, the line stays as the bot's line. No change needed.
- Debug: `-cannedAI '<fast JSON>'` (+ `-cannedDelay s`) answers the interpreter with no network and no key; `-autoSay '<words>'` types and finishes on the stage 2 s after launch. Debug builds only.
- Tanılama lives in memory: my perf relaunches cleared Eren's first calls. Lesson: hands off the phone during his tests.

## 2026-11-30 — evidence that survives, later days arrive visibly

- Tanılama keeps its evidence across relaunches: the request facts (route, model, status, error, duration, tokens;
  never headers, body or words) are written to Application Support/Offload/requests.json, the last 20 (shown 5).
  Tanılama now also lists the last five utterances from the kit's trace, which was already saved with the snapshot:
  route, ops by kind, refusals, date outcomes, call latency, error, length and language (no words).
- Önümüzde has a stack for each later day 1–6 that holds things (prototype model → coming), not only tomorrow.
- A deadline thing is visited at its strip card (it lands from the bot and glows). Gap: when the card sits beyond
  the strip's visible track the strip does not slide to it yet. Things more than six days out with no deadline have
  no home container (as in the prototype); the bot's line names the day.
- Simulator check (-cannedAI): "Kitap iade" on Wednesday → Önümüzde > Wednesday opens, it lands, glows; bot home.
- Sources for the TEMP values: glow 4.2 s = core.js:3283 `GLOW_MS = 4200` and core.css:399 `.is-placed::after …
  animation:o-placed 4.2s` (keyframes core.css:400: full to 35 %, then out); end room 96 pt = core.css:92
  `.o-end{flex:none;height:96px}` (dense: core.css:78, 56 px).

## 2026-11-30 — tokens swapped, strip reveal

- Glow and end room now read Tokens.Stage.Placed.glow / glowFullShare and Tokens.Stage.endRoom (TEMPs gone).
- The tour visiting a deadline card off the visible track slides the strip to it first (stack, as a manual slide),
  waits for the slide, then the bot goes beside it. Simulator: "Burs mülakatı" due Dec 9 → strip slides to its card,
  it lands from the bot and glows.

## 2026-11-30 — Eren's second live test (D51): function first, then motion

- Evidence: the last five requests were all HTTP 200, 0.7–1.4 s, so "anlamadım" is a refusal after parsing.
  New: Application Support/Offload/evidence.json per utterance (route, op kinds, refusal codes, error, latencies,
  prompt versions; no words), file protection complete-until-first-auth, so it can be pulled while locked.
- Dictation ends on silence: `AppModel.silenceEnd` = 1.8 s without new words after at least one (native choice; the
  prototype has no mic). The talk control still ends it at once.
- The gear is gone; the bot's long press opens Settings (also its VoiceOver action "Ayarlar").
- Bot flights as the prototype's motion.travel: the crouch as it pushes off (antic, .07 over .34 s), the move on
  `travel`, the path bowed (min(40, d × .08) × .5) out on `land` and back on `travel`. The pop's bot has its own
  `travel` spring (it rode the faster pop progress before); the pop leaves when both are home.
- Moving a thing from a pop (Bugün değil, a day, a new date) runs the tour with one stop after the pop closes.
- The bot's line follows floatSay/hushFloat: a touch or scroll on the home after 0.4 s hides it, a pop or the stage
  hides it, it comes back with the stage's result; it leaves as it came (quick, 6 pt down).
- A one-thing pile sits where the prototype puts it (core.css:182, 9/7 against 12/12): `GroupView.loneShift` TEMP.
- Root cause of several pop symptoms: the home is drawn twice (sharp + blurred under the pop) and the copies did not
  share open stacks or scroll, and the blurred copy also reported frames (last writer wins). Now `HomeShared` holds
  open work/stacks/day line and the resting scroll; only the sharp copy reports frames; the blurred copy is drawn at
  the sharp copy's resting scroll. Checked: the blurred home under a pop matches the sharp one when scrolled.
- SpringDriver reported its last frame before snapping to rest, so a "done" check could miss it: after the pop's bot
  got its own spring the pop could stay "open" with an invisible scrim that ate taps and scrolls. It now snaps, then
  reports.
- Open: the list re-lays with a jump after a pop outcome that moves a row; "1 days" (kit words); "Staj maili" (a
  pick) does not open its pop; strip-card pops not tuned; work/group/corner morph cuts not yet diagnosed; the
  four-sentence assistant reply layout needs a canned assistant (the fast path swaps long says for its template).

## 2026-11-30 — Eren's D53 motion findings, first pass

- Pile: Tokens.Pile.loneShift / pairSecondShift (theme rules) replace the TEMP. "%lld days" is a plural variation.
- Work morph: the closed and open forms each drew their own backing, so the corner morph never ran (two plates
  cross-faded and snapped, light ↔ dark). Now one `WorkBacking` behind both forms: corners interpolated and the two
  surfaces' colours cross-faded on the same shape by one progress, in the toggle's `stack` transaction, both ways.
  Height against work.open/close.json: 3–10 %, settle 26 vs 26 frames (simulator noise; before: 3 %). A first version
  with its own `.animation` slowed the height (36 %) and was dropped. Mid-frame colour not seen yet: `-slowMotion k`
  (Debug, Anim) reads its argument but the frames were not slowed; to look into.
- Placed glow: it was a squashed box (scaleEffect on the gradient view) and read as a line; now a Canvas ellipse
  120 × 70 at the mark, Tokens.Stage.Placed timing. Checked on the simulator: a soft round light at the mark.
- Top fade (native choice): the home fades out under the status bar over the safe area's top height (`TopFade`).
- Not yet: share-row corners (2), group close as the reverse of open (3), fixed entries (4), carry (6), message box
  positions (7), the list re-lay jump, "Staj maili" pop, strip-card pops, canned assistant.

## 2026-11-30 — the meter survives installs and sample days

- Cause: usage and trace were fields of whichever snapshot was active (a sample load started them empty, a remove
  switched to his), and worse, the sample store sat in Application Support itself, so `SnapshotStore.erase()` (which
  removes the store's folder) wiped Application Support on every sample load/remove: his snapshot, evidence,
  requests and the meter.
- Now: usage and trace live in Application Support/Offload/meter.json (complete until first user authentication),
  written on every persist and injected into every Session (init, load, reset, restore, remove). First launch migrates
  the larger meter of the existing snapshots. The sample store moved to Offload/sample/ (an old root file moves once).
- Debug: `-resetSample [light|full|empty]`, `-removeSample`, `-cannedUsage in,out`.
- Proof: `ios/scripts/meter_check.sh` (one canned call per step): his data 6 / 0.024 $, sample load 7, reinstall 8,
  reset 9, remove 10 / 0.040 $; his snapshot hash unchanged across load, reinstall and reset; evidence, requests,
  meter present at every step. The UI tests' -resetSample launches in between kept the count (5 → 6).

## 2026-11-30 — 4d: the list re-lay after a moving outcome no longer jumps

- The column keeps its old height and comes down on `stack` (`HomeScreen.ColumnFloor`, an animatable min height), so
  the scroll clamp it causes follows the spring frame by frame instead of 74 pt at once. A thing that leaves for
  another day re-lays the list on `stack` (was `settle`), as the prototype's render FLIP (core.js:2093–2101): rows
  below and the clamp run on one spring and stay still on screen; rows above come down with the clamp.
- The blurred copy follows every scroll change at rest (the clamp), not only the resting scroll.
- The pop's landing rect and the carried copy are in scroll-content coordinates (`PopController.at`,
  `Carried.rect(at:)`): they move with the home's scroll.
- Probe: `ios/scripts/reflow_probe.sh [-s slow]` (UI test ReflowProbeUITests, skipped in plain runs; `-probeRun
  motion.<id>` probes the next pop outcome in the app) then `reflow_check.py`. Burs formu → Yeni tarih → Yarın at
  the home's end, scroll 815 → 740.7: largest scroll step per 60 Hz frame 6.39 pt (stack's own over 74.7 pt: 6.99);
  slowed 4×: 2.00 vs 1.75 (frame timing). The blurred copy draws only values the sharp copy drew (gap 0.00 pt).
  The rows' 38 pt steps the probe shows are layout jumps the presentation animates (the probe does not see
  presentation). Video at 4× (60 fps frames, row-profile cross-correlation): the list shifts 1–6 px per frame through
  the close, no single jump.
- Meter check: legacy-layout step (sample back at the root, no meter.json) → sample moved, meter 15 / 0.06 kept.

## 2026-11-30 — the app on the one agent

- `AppModel` holds one `Agent` (was `Interpreter` + `Assistant`): `.assist` → `agent.turn(call, key:)` →
  `.assisted`; "Sına" is `agent.check(key:)`; `session.pricing = config.models.agent.pricing`. Every Session is made
  with `Session(snapshot, usage:, trace:)` from `meter.json` (init, sample load / reset / restore / remove).
- Stage: the date-question phase and the gate source are gone (the agent asks in its own words, `.assistant`). A turn
  that changed things and then asks or proposes shows its changed rows under its words (`Session.lastChanges`).
  The placing and the tour cover every thing in `lastChanges` (also things its actions did not name), with the old
  rules: home order, five visits, the rest in one sweep. Undo is the Session's: one "Geri al" takes back the whole turn.
- Developer log (Settings → Tanılama → "Geliştirici kaydı"; on by default in Debug, off in Release, which has no
  switch): `Application Support/Offload/devlog/`, one file per request (`<UTC stamp>-<n>-held-N-rK.request.json`:
  full request and response bodies, status, latency, transport error, the API error's type and message) and one per
  turn (`…-held-N.turn.json`: a summary — rounds, latency per round, tokens, tools, tool errors, applied, end, model,
  effort, prompt version, API errors — and the kit's whole `TurnBundle` with start and end state). Never headers.
  Ring: 300 files / 40 MB, oldest first. File protection complete until first user authentication. It holds his
  words in full: never copy it into the repo. Pull it from the phone:

      xcrun devicectl device copy from --device 00008150-00185D811EC0C01C --domain-type appDataContainer \
        --domain-identifier com.erendenizk.offload --source "Library/Application Support/Offload/devlog" \
        --destination ~/offload-devlog

  A turn bundle runs again on another model: `swift run Evals --replay <bundle.json> --model haiku` (the `bundle`
  field of a `.turn.json`).
- "Bütün verileri sil" is the only path that removes his things, the devlog, evidence.json, requests.json, meter.json
  (and the key and a sample day); its confirmation says so in one line. Sample load / reset / remove touch only the
  sample file. Debug `-eraseAll` runs the same erase at launch (meter_check).
- Debug canned AI: `-cannedAI '<rounds>'` is the model's side of one turn, an array of rounds of Messages API content
  blocks; request k of a turn gets round k (the last one repeats); tool ids may be left out; `{{today}}` and
  `{{day+N}}` become ISO days from the turn's own "now" line. Example (placing for tomorrow):
  `[[{"type":"tool_use","name":"add","input":{"title":"Kitap iade","day":"{{day+1}}","when_said":"yarın","span":"kitap iade"}}],[{"type":"tool_use","name":"say","input":{"text":"Yarına koydum."}}]]`
  with `-autoSay "yarın kitap iade" -resetSample light`: stage (heard row, line) → tour to Önümüzde > Yarın → land
  and glow → bot home, "Yarına koydum. Geri al". A three-change turn (add, move, close) shows three rows and visits each.
- Meter check: one canned request per step; meter +1 call and devlog +2 files per step, through load, reinstall,
  reset, remove; legacy layout PASS; erase all → no things, meter 0, evidence 0, no devlog / requests / sample, and
  the next launch the same: PASS.

## "Bu yanlıştı" (Debug, 2026-11-30)
- A long press (0.6 s) on the bot's floating line flags the newest turn in the developer log: a file `<stamp>-<seq>-<utterance>.wrong.json` {at, turnFile, utterance} beside the turn bundle. The bot nods and the phone taps (selection). Debug builds only; nothing in the app changes. Pull with the devlog (devicectl, readable while locked); `ls devlog/*.wrong.json` lists the flagged turns.

## First live check on the one-agent kit (2026-11-30, Eren's phone, sample day "Hafif", build c3e7563)
Model claude-sonnet-5-5, effort medium, every request HTTP 200, no transport or API errors.
- T1 "Yarın kitabı kütüphaneye iade etmem lazım": 1 round, 2302 ms; tokens in 4, cache write 9132, out 248; add (Kitabı kütüphaneye iade et, myself, 2026-11-29) + say. End state right.
- T2 "Attığın zaman" (a fragment; the fixed 1.8 s silence end cut him): 2 rounds, 1825 + 1428 = 3253 ms; cache read 20983, cache write 2926, in 6, out 284; round 1's ask held two questions and the voice check rejected it (toolErrors 1); round 2 asked one; nothing applied. Right for a fragment. Led to the adaptive silence end (ed6dd74).
Sentences 2–5 were not said yet.

## App icon (2026-12-01, provisional)

- `Assets.xcassets/AppIcon.appiconset/AppIcon.png` is now `sketches/icon/export/offload-icon-tas.png`
  (the bot rising from the bottom edge, stone world; direction approved by Eren via the lead), written as opaque RGB
  (its alpha was 255 everywhere). Single-size universal 1024, no dark or tinted variants yet: those come with the
  refined icon set. **Provisional.**
- Checked on the simulator home screen: `ios/reports/app_icon_home_sim.png`.
