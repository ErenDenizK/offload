# 06 Engineering: what the native build taught

Scope: how Offload's iOS app (SwiftUI, own design system, 562 commits in 5 days, 2026-11-28 to 12-01) was engineered and verified. Numbers are from `ios/reports/*`, `ios/BUILD_LOG.md`, commit messages. "(inference)" marks my reading, not a repo statement.

## 1. Architecture that worked

**Done.** Logic lives in two Swift packages with no UI imports: `OffloadCore` (model, strict JSON parser, validator, reducer with undo and idempotent batches, tr/en date parsing, planner) and `OffloadKit` (agent tool loop, Session state machine, offline queue, usage meter, snapshot store, home/pop derivations, speech protocol, eval runner). Both build with `swift test` on Linux (`/opt/swift`, Swift 6.0.3). The app target (`ios/Offload/Offload`) holds only views, motion, Metal light, feedback, debug. The same Core types feed prototype fixtures (`design/fixtures`) and the native app.
**Bought.** A cloud session with no Xcode shipped Core, Kit, the AI agent, the eval set and all generated token code. Counts: 81 Core tests (424 cases incl. seeded fuzzing) and 110 Kit tests early; 184 `@Test` functions at the end plus 73 eval cases (`OffloadKit/Evals/cases.jsonl`). The Mac session wrote only under `ios/Offload/`, `ios/scripts/`, `ios/BUILD_LOG.md`. Zero-warning builds were a stated gate.
**Cost.** The Linux toolchain was installed per container and "may vanish" (STATE.md); a container restart needed a reinstall and an environment that allowed `download.swift.org`. A breaking kit change (§54: Interpreter+Assistant to one Agent) shipped as `AGENT_MIGRATION.md`, a removed/added table the Mac session had to apply before the app compiled again. Cross-session ownership needed a message to the lead for any change outside one's folders.
**Rule.** Put everything that is not pixels or timing in packages that run on the CI box's OS. Fake the network with a scripted transport (`CannedTransport`/`ScriptedTransport`, launch flag `-cannedAI` for the app) so the agent loop is tested without a key. When a package API breaks, ship a migration table (removed → use instead), not a diff. Give each session a write-folder list.

## 2. Prototype → native port

**Done.** A browser prototype was frozen at v13 (`design/reference/prototype_v13.html`). `design/tokens.json` is the single source; `design/generate.py` (stdlib only, deterministic, `--check` exits 1 if stale) writes `Generated/Tokens.swift`, `Worlds.swift`, CSS and JS. Springs are stored as physics (m=1, k=(2π/d)², c=4π(1−b)/d), identical to `Spring(duration:bounce:)`. `extract.js` ran the prototype's own sources to emit values, so no numbers were retyped. Goldens (`design/capture.js`) were compared with `compare.py` (CIEDE2000, per-region, global offset search) against Simulator captures from a `-gallery <state>` launch (`capture_sim.sh`). Motion: the app logs element rects per frame (`MotionProbe`), `compare_motion.py` aligns onset and compares to the prototype's recorded frames.
**Bought.** Layout parity held to about ±3 pt on 34 states (parity_step7). Early still-state frame mean ΔE 3.3 to 6.7 and p95 12 to 46 (home.light 3.28/14.84; strip.pos2 3.3/15.35). Pops and menus ran 8 to 20 mean ΔE, p95 70 to 85 (pop.done 16.2/84.5). Worlds: light shader against GLSL at a pinned uT, p95 4.45 / 3.95 (target ≤ 8). Token generation was the clear win: `World.stone(0)` equals Tokens for 90 role×area pairs bit for bit, checked by `world_parity.sh`.
**Cost / waste.** Colour parity never fully passed against the frozen goldens: spec said region p95 ΔE ≤ 5, whole frame ≤ 6; most rows stayed above (inference: caustics at another light time, SF Pro Rounded vs Inter, blur kernels; the report blames the light time and a constant [3,-2] offset). Shadows, text and blur were declared "accepted tolerance". Motion recordings turned out to be wrong in places (browser frame timing: 3 to 4 pt lag; a FLIP glitch jumping 17 to 31 pt in frame 1; a layout snapped at the end). The lead ruled "the token spring is the truth, not the recordings" (2026-11-30), which made ~40 "FAIL" rows moot. Eren's phone then overrode the prototype repeatedly (bot size, scrub hold removed, tap ring removed).
**Rule.** Generate platform tokens from one JSON and test the generator for determinism. Use stills for layout (pt offsets) and for a few colour checks; do not chase colour ΔE on lit, blurred or text regions. Parity is for getting from zero to "close"; after the first phone session the phone is the authority. Treat recordings as evidence, not law: define the motion rule in tokens and measure native against the rule.

## 3. The morph engine

**Design (`morph_engine.md`).** A shared-element transition is one plate on one spring progress p. A pop is core.js `popDrive`: one plate from the source rect to the card rect, frame and corner radius on p; two skins (card opaque from p 0, source over it at 1−ramp(p,.05–.7)); a copy of the source content rides the plate and fades out (0–.45); card content fades in (.25–.75); both clipped to the plate. The source is hidden (opacity 0) while it is the pop's source. Stacks and work plates use the `stack` spring with per-piece stagger. Staggered pieces each run on their own channel in `StaggerDriver` (one display link per set): a piece at rest waits its stagger, a piece in flight or waiting turns at once keeping its velocity.
**Measured.** Rect error against recording or rule (pass: rect ≤ 3 pt, radius ≤ 2 pt, settle within 2 frames): row→pop 0.28 pt; strip card→pop 0.01 open / 0.52 close; piece→pop 0.01/0.31; share→pop 0.00/0.13; overview 0.01/0.39 to 1.53; work 1.35 to 1.84 (two runs flagged FAIL at settle 25/26); work day plates 0.11 to 0.19; group vs stack rule 0.65 to 1.54, day line 1.20 to 1.73. Mid-flight reversal: before, pieces held 79 ms (4.7 frames) before turning and a folded piece flashed to opacity 0.47; after, 0 ms hold for every piece, no frame-to-frame step above the piece's own flight step (≤ 4.8 to 9.8 pt).
**What made it hard.** (a) SwiftUI's delayed springs cannot reverse: a pending `.delay` still fires after a reversal and an in-flight one is added to, not turned. Fix: own display-link driver. (b) The home is drawn twice under a pop (sharp + blurred), and copies drifted apart on scroll and open stacks; also last-writer-wins on frame reports. Fix: `HomeShared` state, only the sharp copy reports. (c) `SpringDriver` reported its last frame before snapping, so "done" was missed and an invisible scrim ate taps. (d) The simulator drops frames under load: driver-driven morphs ran on fixed 60 Hz steps, SwiftUI-animated ones ran 4× slowed and rescaled, and the pop log waits for rest. (e) Content that rides the plate (leaf digits, share row text, piece content) needs its own fade windows or it shows twice (logged: no frame shows both).
**Rule.** For any shared-element transition: one progress value, one plate, source hidden while in flight, content cross-faded in windows of p, spring as a token. Write the morph's acceptance table first (rect/radius/settle thresholds, both directions, two runs) and make it a script (`morph_table.py`) so every change re-runs it. Build interruptible motion on your own spring driver if your framework's delayed animations cannot be reversed.

## 4. Motion and feel

**Tokenised:** all springs (`pop`, `popClose`, `stack`, `settle`, `menu`, `scene`, `travel`, `land`, `quick`, `press`), press scale .97, ramps (`plateSkinFade`, `cloneFade`, `cardContentIn`), stagger (`MenuStep.delay`), quality tiers. Every app spring goes through `Anim.spring`, so Reduce Motion becomes a short fade centrally. Values with no prototype number go in `Theme/NativeChoices.swift`, each tagged with its ledger id; unknown ones are marked `TEMP`, and `motion_coverage.md` lists TEMPs with file:line.
**Bot rig:** blink (3 to 7 s, 0.16 s, 15 % doubles), breath (bob ≈ 0.4 pt at 3.4 s), gaze drift (every 2 to 6 s), mood easing, three gestures (nod 800 ms, settled breath 1.9 s, settle 450 ms). Rig runs at 30 Hz; it is held still inside pops because a live bot under the blur doubled frame time on the simulator (~30 ms/frame). `rest_rig.md` is a numbers-only proposal ("livelier": squash 1.8 %, float 3 units) that waited for Eren's verdict.
**Light shader:** Metal pass at Q2 (30 fps) plus composite; per-world function (`seafloor`, `curved`) ported line by line from GLSL; phase integrated (`phase += dt × speed`) so a fullness change does not jump the pattern. Adaptive quality: `QualityGovernor` steps down below 55 fps, up after 10 s calm (not measured on the phone).
**Judged only on the phone:** the press haptic at touch-down, sound mixed with his music, the voice-driven light ("not yet heard"), Turkish speech, whether the bot "feels alive", whether taps land right after a talk. `self_check.md` found 16 items claimed on the phone with code but no test or picture as evidence.
**Rule.** Tokenise springs as physics, route all through one function that honours Reduce Motion. Keep a coverage table (motion → token → built/partial/missing → evidence) and a TEMP ledger. Record which feelings are un-testable off-device so nobody claims them.

## 5. Performance

**Method.** Simulator first (iPhone 18 Pro, 60 Hz): `-gallery perf.<scenario>` runs a scripted scenario with a display-link frame meter and `phys_footprint` memory (`Debug/PerfRun.swift`). Device once, with Eren's yes, by cable (iPhone 17, 120 Hz, 2026-12-01 13:24), adding light GPU time per command buffer (`gpuEndTime − gpuStartTime`). Simulator numbers are not device numbers: the same pre-motion build measured differently on different nights ("the simulator is simply busier").
**Findings, suspected vs real.**
- Pop on simulator: p50 49.5 ms, 93 of 97 frames > 16.7 ms. Cause: reading `p` in `HomeWithPop`'s body rebuilt both home copies (Canvas plates + 16 pt blur) every spring step, not the blur itself. After: p50 16.7 ms, still 53 to 64 frames > 16.7. A bot with its own Canvas blur inside the blurred copy pushed every frame to ~45 ms.
- Second pass (556d58b): `PFade` and `DriverFade` still built content inside a p-reading body (2 HomeScreen bodies per frame) and a `@Environment` read outside a body logged a backtrace every frame. Main-thread samples 1450 → 440.
- Device: 120 Hz holds (p50/p95 8.33 ms) for light, idle and scroll (6 to 9 frames > 16.7, one 38.7 ms probably first-sweep layout, inference). The pop still lost: 83 of 670 frames (12 %) > 16.7 ms, p95 25 ms, 184 MB. Light GPU read 2.21 to 2.35 ms at idle but 0.69 to 0.9 ms while moving; "most likely the GPU is clocked down when idle; not proven" (no Instruments trace). The budget was 2.0 ms.
- Picker (801afd4): sweeping fullness recoloured the whole live home every frame (p50 156 ms). Fix: **still copies** (fixed-world snapshots of the home; only their opacities move; the light alone follows the live world; one recolour on release). Result p50 156 → 16.7 ms (p95 ~50); spikes only where copies are built.
**Cost.** Still copies need an extra held-world state (`heldWorld/shownWorld`), a second world's worth of draw (~8.5 MB for the pop's two home copies) and a snap at the recolour. Open at end: pop blur copy on device; tour, stage, live rig, finger scroll never measured.
**Rule.** Look at what a body reads before looking at what is expensive: a per-frame input read in a large body is the usual cause. Put continuous change on opacities of pre-built copies. Take one device run early; record the GPU clock caveat.

## 6. Debug surface

Debug-only launch arguments (`-gallery <id>`, `-world/-worldFullness/-worldFlip`, `-resetSample light|full|empty|stack9`, `-removeSample`, `-cannedAI/-cannedDelay/-cannedUsage`, `-autoSay`, `-waitPhase`, `-slowMotion k`, `-botStill`, `-stillLight`, `-lightTime`, `-pickerSweep`, `-eraseAll`, `-popBotLive`); a Gallery that renders every manifest state and `parts.*` (e.g. `parts.signs`, `light.only`); sample datasets (light, full, empty, stack9); a device-side developer log, one file per request/turn (request/response bodies, tokens, latency, never headers) pulled with `devicectl device copy from` and readable while locked; "wrong" flag by long press on the bot's line writes `*.wrong.json`; a build stamp (`OFFLOAD_COMMIT`, `OFFLOAD_BUILT`, with `+local` for a dirty tree); a replayable turn bundle (`swift run Evals --replay bundle.json --model haiku`). Capture determinism: fixed light time, fixed status bar, still bot, worlds from launch arguments are never stored (an earlier `-worldFlip` leaked into a later recording), `-slowMotion`.
**Paid most.** (1) Launch args for deterministic states: every parity, motion, video and UI test depends on them. (2) The device devlog: the T80 bug and AI behaviour were analysed from it. (3) The build stamp: with several installs a day, "which build does he have" mattered. (4) `-cannedAI`: no key, no network, repeatable tours.
**Cost.** One bug of the debug surface: sample load once called `SnapshotStore.erase()` on a folder that held his data (wiped Application Support on each load); fixed by separate stores plus `meter_check.sh`. A debug relaunch for perf cleared his in-memory diagnostics.
**Rule.** Build the Gallery and launch-arg harness before the second screen. Debug state must never share a store with real data; test that with a script.

## 7. Tests

Unit: Core/Kit as above. Scripted evals: 73 agent cases through `EvalRunner` with a fake transport, a `--live` mode using a key from the environment only, and a flaky-API case (answers well once, then badly). UI tests (13 files) are named after reported bugs: `StageRoundTripUITests` (taps after stage open/close), `TourCutUITests`, `BottomZoneUITests`, `PopDragUITests` (5 cases), `DataPathsUITests`, `BotLineUITests`, `StageWaitUITests`, `EdgeToEdgeUITests`, `RowWidthUITests`, `ReflowProbeUITests` (the test makes the app probe itself, then `reflow_check.py` reads rect jumps). A UI count of 17 passed, 1 skipped at 556d58b. Report-style checks: `meter_check.sh` (usage meter grows by exactly one call per canned turn through load/reset/remove/reinstall/erase), `world_parity.sh`.
**Flaky / wrong-reason.** `BottomZoneUITests` fast drags passed 5/5 only because a lazily created `Feedback` (~235 ms on main) stalled the first touch and shortened the fling (191 vs ~290 pt). A launch touch made it 0/5; removing only that touch gave 3/3 again. The test was passing for a wrong reason. Fix: create Feedback on purpose at 0.4 s, drag slowly. Also: simulator text injection followed immediately by a tap truncated input ("Cumaya ka"): a tool artefact, left with a pause. `StageRoundTripUITests` does not reproduce T80 #1.
**Rule.** Name a UI test after the bug report; never edit a test to pass, find why it flipped. A test that passes only with an accident in the app is a finding. Do not trust a UI test for gestures that depend on first-touch timing.

## 8. Install and device discipline

`install_phone.sh`: signed xcodebuild with a Personal Team, `devicectl device install`, launch; `NO_LAUNCH=1` installs without opening; build stamp passed as build settings. About 3 min clean by cable; later installs over the local network. Standing rules (lead, 2026-12-01): pull the devlog before any install; if it shows a tap within 5 minutes, wait; two items per install; report commit, stamp and transport; never drive his phone (launch, perf, typing) unless asked. Why: 972375d "closed the app under him" while he tested; a perf relaunch cleared his first calls.
Other facts: a locked phone cannot be launched into by `devicectl` (blocked the first 120 Hz numbers until Eren agreed to a run); the devlog is readable while locked. Eren's tester notes are Turkish (`test_guide_tr.md`).
**Rule.** The user's phone is a shared resource with a human on it. Install without launching, gate on his last touch, log what is on the phone in one file (`NEXT.md` has commit, time, transport).

## 9. Bugs that resisted

| Bug | Attempts / how found | Lesson |
|---|---|---|
| T80 #1 taps land a few points low after a spoken talk | Open at end. Tried: tap ring (shown, then removed in §62), event-tap and open-event devlog logging, `StageRoundTripUITests`, `TourCutUITests` (neither reproduces), analysis: insets and origin constant, no global offset; a row moved 56 pt in 3 s after a held turn and two taps above it opened nothing. | A bug that needs the user's hand needs capture of what each tap hit and every source's frame at that moment; build that before the second guess. |
| Pop janks (simulator p50 49.5 ms; device 12 % frames > 16.7) | At least 3 rounds: body-reads-p, nested blur Canvas, per-frame environment read. Device pass still open. | Measure on device; the simulator may mislead in either direction. |
| Pop stuck open with invisible scrim eating taps | Found via the motion log: SpringDriver reported before snapping | Report final state after the snap. |
| Pop symptoms from two home copies | Found by comparing blurred and sharp copies | Single owner of state shared across copies. |
| BottomZone test (above) | Root cause by A/B across commits (base 5/5, a37125b 0/5) | Bisect with counts, not with a single run. |
| Sample load wiped user data | Meter check script | Separate stores. |
| List re-layout jumps after an outcome; "Staj maili" pop does not open | Logged as open at BUILD_LOG; `reflow_probe.sh` built; (inference) closed later by the probe. | Build a probe, not a guess. |

## 10. Day one / do not bother

| Do on day one | Do not bother |
|---|---|
| Packages for logic, `swift test` on the cloud box | Colour ΔE parity on lit, blurred or text regions |
| One tokens JSON + generator with `--check` | Matching recorded browser frames beyond the spring rule |
| `-gallery` states and launch-arg determinism | A perf pass on the simulator for absolute numbers |
| Debug device log + build stamp | Scrub-style invented interactions the prototype never had |
| Motion table with token springs and TEMP ledger | A second prototype of what the phone will decide |
| One device perf run before big motion work | Tuning the rig before he has used the bot |
| UI test per reported bug | Cleanup-style records passes without a code check (the self-check found stale rows) |
| `install_phone.sh` with NO_LAUNCH and the quiet-phone rule | |

## Method → verdict

| Method | Verdict | Evidence |
|---|---|---|
| Logic in Linux-testable packages | ACCELERATED | Core+Kit shipped agent, evals, 184 tests, 0 warnings with no Xcode |
| Tokens JSON + generator | ACCELERATED | `Tokens.swift` bit-identical stone(0), `--check` |
| Still-state ΔE parity | USEFUL | Layout ±3 pt got right; colour never passed |
| Colour ΔE chase | WASTE | frame p95 12 to 85 stayed; accepted as tolerance |
| Motion probe vs recordings | PAINFUL BUT NEEDED | Found real bugs, but recordings had 3 to 4 pt lag; ruling made the spring truth |
| Morph acceptance table | ACCELERATED | rect errors 0.00 to 1.84 pt across 9 cases |
| Own stagger driver | PAINFUL BUT NEEDED | hold 79 ms → 0 ms |
| Perf scenarios on the simulator | USEFUL | found rebuild-per-frame (49.5 → 16.7 ms), absolute numbers unreliable |
| One device perf run | ACCELERATED | showed pop is the one device problem; light GPU idle caveat |
| Still copies for continuous change | ACCELERATED | picker sweep 156 → 16.7 ms |
| Launch args + Gallery | ACCELERATED | every capture and test depends on them |
| Device devlog and build stamp | USEFUL | T80 analysed from it; open bug still |
| UI tests named after bugs | USEFUL | one passed for a wrong reason and was caught; T80 not reproduced |
| Self-check of records vs code | USEFUL | 16 unevidenced claims, stale rows found |
| NO_LAUNCH + quiet-phone rule | PAINFUL BUT NEEDED | followed a session that closed the app under him |
| Rig proposal as numbers-only report | NEUTRAL | waited days for a verdict (inference: low cost, no decision yet) |
