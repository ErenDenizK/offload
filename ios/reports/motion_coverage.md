# Motion coverage (device build, 2026-11-30)

What each motion in the spec and tokens does in the build that runs on the phone (not only the Gallery).
Status: **built** = on the token spring, interruptible, checked on the simulator. **partial** = there, but not
the recorded shape. **missing** = not there.

| Motion | Spring / token | Status | Notes |
|---|---|---|---|
| Press squash + release on every tappable | `press`, Press.scale .97 | built | `PressTap`: rows, strip cards, share, work back, group titles, pieces, bot, day line, strip label, Hepsi, past-day stacks, stage controls; menu parts via `PressStyle`. The haptic at touch-down is TEMP (selection): the spec's contact moments have none for a plain press. |
| Mark dot squash (1.08 × .84, +1 y, 110 ms) | Marks.pressScale | built | The mark squashes with its pressable (environment `pressing` from PressTap). |
| Row settle (row → done / dropped) | `settle` | built | AnimatedHeight on settle; matches the row.settle recording. |
| Outcome transitions (Bitti / Bırak → list re-lays) | `settle` | built | The choice and Geri al run inside `withAnimation(settle)`; rows fade/scale in and out; the bot line bubble transitions. |
| Mark state change (open → done fill) | `settle` | partial | Follows the row's settle; no separate fill morph. |
| Strip momentum / snap, day-bar window | `stack`, Strip.momentum | built | SpringDriver; 3.1 % against strip.slide. |
| Group open / close with plates | `stack`, StackPieces | built | 3.6–4.9 % against group.open/close; the plates sliding under is approximated by the bottom room. |
| Work open / close (segment → column, corner morph) | `stack` | built | The segments become the columns, and the title, hour, leaf and backing each move as one element (matched geometry). The backing's corners morph 18 18 0 0 → 20 20 8 8 on the same spring (MorphPlate). |
| Pop open / close from every source | `pop` / `popClose`, Pop ramps | built | Rows, strip cards, shares, pieces. Blur in the tree from the first frame; the bot beside the sentence, never behind the choices. |
| Menu ↔ sub-menu with stagger | `menu`, MenuStep | built | |
| Deadline overview open / close | `pop` / `popClose` | built (new) | From the strip label or Hepsi; tap outside closes; card spreads from spreadScale. Parity 4.58. |
| Past open / close, week switch | `pop` / `popClose` / `menu` | built (new) | From "Dün n şey kapandı"; day stacks open on `stack`. Parity passes (1.64). |
| Day line open / close with pieces coming down | `stack`, MenuStep.delay | built (new) | Rows come down from the line in turn; height on stack. Parity 2.85. Not yet compared frame by frame with dayline.open.json. |
| Stage open / close | `scene` + `travel` | built (new) | Stage fades on scene; the one bot travels rest ↔ stage on travel at scale .8 (stage.open / stage.close shape). |
| Words appearing on the stage | `quick` | partial | Each new part fades in (text interpolation); the prototype's 0.24 s per word is not paced. |
| Caught-word ground drawing in | `stack`, Highlight | built | While listening, the words come in plain. When the answer arrives (Placing.caught), the spans light in the transcript and the ground grows across each one on `stack`; uncaught words stay back. Not tried end to end: it needs a key. |
| Lyric dim while thinking | Surfaces.lyricDim | built | |
| Placing tour (the bot takes each thing to its place) | `travel`, `land`, Stage.Hold | built | Prototype `place`/`visit`/`endTour` (Home/Tour.swift, HomeView.runTour): after the heard hold the bot leaves the stage for the first thing; in home order, up to five visits: the stack it goes into opens (stack), the home scrolls on `travel` only when the thing is outside the comfortable band (0.2 H … H − 170), the bot goes beside it (scale .62), the new thing leaves the bot and lands on `land` from scale .35, glows 4.2 s in its colour (radial 120 × 70 at the mark, 26 %), contact `land`, nod. The rest arrive together; any touch finishes it at once; then the bot travels home and the line stays. Tried on the simulator with `-cannedAI` (Debug): Waiting opens and Babamı ara lands, the home scrolls to Yarın, it opens and Kimya ödevi lands, the bot returns. Things with no row on the home (a later day) are not visited (as the prototype). A deadline with no row lands at its strip card; the strip slides to it first (stack). |
| Bot rest / attend / travel / nod / settle | `travel`, pop progress, rig gestures | built | The rig is ported (blink, breath, drift, moods) with the prototype's three gestures (rig `gesture`): the nod (800 ms, two dips with a squash, eyes down) after Bırak; the settled breath (1.9 s: a breath in, then it sinks, eyes soften) after Bitti, a share, a whole work, and when placing ends (held); the settle (450 ms sink) on arrival after every travel rest ↔ stage. Other outcomes (Bugün değil, Geri al) have none, as in botFeel. The squash is drawn from the bot's foot (viewBox 50, 92). Native choice: the gesture starts with the outcome (delay 0), as the prototype defines no delay. Travel rest ↔ pop slot runs on the pop's progress along the path rule. In a pop or sheet the rig holds still (TEMP; `-popBotLive` measures it live). |
| List re-layout when things appear or leave | `settle` | built | Today rows; groups re-lay on stack. |
| Scroll physics and the bottom fade | native, Surfaces.homeFade | built | |
| Keyboard on the stage | `scene` | built (new) | The lyric holds still; the controls ride above the keyboard; the home behind does not move. |
| Reduce Motion | reducedMotionFade | built | Every app spring goes through `Anim.spring`: with Reduce Motion on, a short fade. The press squash is off, the light holds still, and the bot rig neither breathes nor drifts (it still blinks). |
| Low Power Mode, adaptive light quality | QualityRules, Background.quality | built | QualityGovernor measures the app's frame interval over 60 frames, steps down below 55 fps and back up after 10 s calm, at most once every 3 s, between Q1 and Q2. Low Power Mode and Reduce Motion hold the light still (Q0). Not measured on the phone. |

## Needs the phone
- 120 Hz frame times, Metal GPU time, energy, launch time.
- The haptic feel of the press at touch-down (TEMP selection) against the contact moments.
- Turkish speech end to end (DictationTranscriber tr_TR): started on the phone with no error; no words were spoken in the test.

## TEMP values awaiting tokens (file:line, 2026-11-30)

Every `TEMP` in `ios/Offload/Offload/` (outside `Generated/`), with its prototype source where there is one. The lead
turns these into tokens in one batch.

| Value | Where | Prototype source |
|---|---|---|
| Floating bot line gap above the bot, 10 pt | Views/HomeView.swift `BotLineView.lineAboveBot` | core.css:389 (`bottom: 24px + safe-b + bot-size + 10px`) |
| Carried thing's scale in the bot's hold, .35 | Views/HomeView.swift `HomeView.heldScale` | core.js:762 (`land` from sx/sy .35) |
| Touch-down haptic (selection) on every press | Theme/Press.swift:25 | none (the spec's contact moments have no plain-press haptic) |
| Bot long press → Settings, hold 0.5 s | Theme/Press.swift:9–11, Home/HomeScreen.swift:22 | none (asked; the prototype has no Settings) |
| Pop bot held still while it travels (`-popBotLive` runs it live) | Pop/PopHost.swift:185, :202 | none (simulator frame cost; measure on the phone) |
| Row model comment "TEMP sample" | Home/Row.swift:3 | stale wording (fixtures have landed); no value |

The old table's "Settings gear at the top-right" row is gone: the gear no longer exists (long press on the bot).

### Native choices (not TEMP: no prototype number to port)

| Choice | Where | Why |
|---|---|---|
| Carry ride is rigid with the bot; only the rise into the hold runs on `carry` | Views/HomeView.swift `carried(_:bot:)` | SYSTEMS.md:83 describes `carry` as a follower spring (.20 s) targeting the bot; the native bot moves on SwiftUI's `travel` animation, so a per-frame follower is not ported |
| Day bar scrub hold 0.3 s | Home/StripView.swift `StripView.scrubHold` | the prototype has no scrub (its bar drags at once); lead's ruling 2026-11-30 |
| Dictation ends on silence: 1.8 s after words that look finished (≥ 4 words and the recogniser's final result), else 3.0 s | AppModel `silenceEnd`, `silenceEndUnfinished`, `finishedMinWords` | native choice (lead 2026-11-30, after "Attığın zaman" was cut); not yet heard on the phone |
| A pop's plate reads as landed below p .02 (the carried copy takes its place) | Views/HomeView.swift `HomeView.landedAt` | hand-over threshold, no prototype equivalent |

## Eren's open visual items (kept current; he must never have to repeat one)

State: open / built `<commit>` (pushed, simulator-checked, not on the phone) / on the phone since `<commit>`.
The phone has 0af01e4 (installed 2026-12-01 19:42 over the local network, stamp "0af01e4 · 2026-12-01 19:42").

| Ledger | Item | State |
|---|---|---|
| T67 #1 | Share row (Literatür özeti) narrower than every row | on the phone since 2bbf265 (built 8c02b17; 358 → 370 on a 402-pt phone; regressed in fc130d9); RowWidthUITests |
| D64 #2 | Status-bar band not dimmed/blurred under overview, pops, sheets | on the phone since 2bbf265 (built fb3ddd2; scrims edge to edge; EdgeToEdgeUITests samples the band) |
| D64 #4 | Bot 20 % larger | on the phone since 2bbf265 (built 5253fea; 56 → 67.2 pt, pop slot 40 → 48, stage follows; one TEMP factor) |
| D59 #17 | Placed glow wrong on small rows in stacks | on the phone since 2bbf265 (built bdae348; clipped to the piece's own 12-pt corners) |
| D64 #3 | Bottom fade starts too high | on the phone since 2bbf265 (built 2a52c5a; was 184/108/48 pt from the screen bottom; now the prototype's 150/74/14) |
| D59 #18 | Marks tilt on press-and-hold | on the phone since 2bbf265 (built 2bbf265; the mark's own squash removed; only the plate presses) |
| D59 #12 | Work open: text and calendar-leaf flash, dark flash | on the phone since 3ddf0ea (built 6b4c718; title, hour and leaf drawn once and moved) |
| D59 #13 | Share line ("6 saati bitti bugün") vanishes on close instead of fading/moving | on the phone since 3ddf0ea (built 6b4c718; the band block fades on the card-content ramp) |
| D59 #14 | Shared texts travel as one element between strip card ↔ pop, row ↔ pop, piece ↔ pop, work ↔ pop | on the phone since 3ddf0ea (built 8c92933; card: title, hour, leaf; piece: mark, title; row and share were one element already); the card's area word travels too since 55c4a8b (built e4a4fe8) |
| D59 #20 | Tap: the bot arrives first, then its sentence, then the options, staggered | on the phone since 3ddf0ea (built 3ddf0ea) |
| T67 #2 / A68-01 | The bot always on top (never behind choices, pop or plates, at rest and in flight) | on the phone since 3ddf0ea for the pop (drawn last); the tour bot was already above all |
| D59 #19 | Group close: children pass behind the header (z-order) | on the phone since 55c4a8b (pieces masked at the title's bottom edge) |
| D59 #21 | Bot roaming, less scripted (numbers and a two-line rule to the lead first) | on the phone since 54e526b (overlap, title stop at a closed stack, seeded variation; see the three versions below) |
| D64 #15 / A68-04 | Visible changes only after the talk ends | on the phone since ed6dd74 (built 092de6d; home frozen while the stage is open; a talk ending in a question or proposal tours lastChanges as it closes) |
| POOL | Developer "bu yanlıştı" mark on the last turn (Debug) | on the phone since 15ca3a3 (long press on the bot's line → `<utterance>.wrong.json` in the devlog) |
| D61 #1 / POOL | The stage shows the talk's earlier exchanges (prototype .o-stage-past) | on the phone since 15ca3a3 |
| D64 #5 / A68-02 | The light reacts to his voice while dictating, then to touch (tilt later) | on the phone since ea655ab (voice not yet heard on the phone) |
| D70 #1 | Day bar scrubs at once (no hold); vertical drags from the strip scroll the page | on the phone since 2ceb85d (built ac3b4b8) |
| D70 #2 | Strip card ↔ pop: the leaf's weekday and number change size with the leaf, nothing snaps | on the phone since 2ceb85d (built a2b8ae6) |
| D49 #4 (VISUAL_ITEMS row 7) | Bottom faded zone swallows taps | checked: taps work 94 pt from the bottom (BottomZoneUITests); nothing to fix since 2a52c5a |
| D70 #3 / T80 #2 | Stage history: when listening ends the talk fills the stage as one column, the bot last | on the phone since fdd1ed6 |
| T80 #1 | Taps land a few points low after the stage | open: not reproduced on the simulator (StageRoundTripUITests passes); diagnosis build (tap ring + devlog events) on the phone since 3d049c5; no taps logged yet |
| T80 #3 | Two-pile sign: front mark large, the second diagonal behind, the pair centred | on the phone since d2cd445 (built bc482dc) |
| D81 A | Deadline pop: a tap or drag on its card or talk no longer closes it; the home behind never scrolls | on the phone since d2cd445 |
| D81 B | Open stacks: squares with 9+ things, half rows only where names fit; sample "Dokuzluk yığın" (-resetSample stack9) | on the phone since 7c9cdd4 (built c0c753f) |
| D81 stage bot | The bot on the stage at 1.5× its rest size; the text column moves with it | on the phone since 7c9cdd4 |
| Worlds 2 | Stone's fullness (Erik ve kayısı → Lamba → Mücevher): developer Settings → Ortam slider | on the phone since be39947 (built 15d7364) |
| Worlds 3 | Water (Lagün → Derin deniz), sand floor, today's light: developer Settings → Ortam → Su | on the phone since 1e136a9 |
| Worlds 4 | Water's curved light (kıvrık ağ), with listening and settling carried over | on the phone since bce1f4c; not measured on the device yet |
| T76 #4 | The bot's line opens sideways out of the resting bot along the bottom, "Geri al" at the far end, draws back into the bot | on the phone since 4623eaa (built bd4a0c5) |
| D70 #3 wait | After 2 s of silence the mic goes off, the stage stays with the talk so far, the bot last; bot closes, mic listens on | on the phone since 4623eaa |
| Worlds 5 | A change of world (developer picker): colours on one spring, the two lights cross-fading | on the phone since d0c9fa0 (built cc5125b) |
| D51 #11 | The bot's line leaves by itself after 8 s in view (waits while touched or touring) | on the phone since d0c9fa0 (built 96b5aa6) |
| Light settle | The light gathers where a thing is done, dropped, shared, worked or lands (gain 0.9) | on the phone since d0c9fa0 (built a21f90d) |
| D51 #12 | Marks centred on their area centroid (the moon, the drop) | on the phone since d0c9fa0 |
| Stage past | Day headings, the answer's time and the heard rows in the stage's past | on the phone since 79d64ac |
| Sound | Ticks mix with his music (ambient session); the listen sound before the mic opens; the held sound | on the phone since a37125b; his music keeps playing: needs his check |
| Worlds 5 RM | Reduce Motion: a change of world dissolves (0.2 s) instead of the spring | on the phone since a37125b; not run |
| First touch | No 235 ms stall on the first touch (Feedback made after launch) | on the phone since 0ac721c |
| Icon | App icon: the bot rising from the bottom edge, stone (provisional, single size) | on the phone since 997c7f3 |
| T85 #1 | Stage bot keeps its rest size (D81's 1.5x withdrawn, §62) | on the phone since 7b6efec |
| T85 #4 | No tap ring | on the phone since 7b6efec |
| T85 #3 | Dictation opening: no flat foot or cut shadow (bot canvas with room) | on the phone since 7b6efec |
| T85 #2 | Pop and stage open/close rebuild the home less (measured on the simulator) | on the phone since 7b6efec |
| T85 #7 | Day window on whole days while dragging | on the phone since 7b6efec |
| §60 | Settings native: gear on the wait bar, list + pages, Claude key under Bot | on the phone since 7b6efec |
| §63 | World picker: full-screen, finger-driven cross-fade, vertical fullness slider | on the phone since 7b6efec |
| T86 #15 | Mic tap with nothing heard stops and stays (wait phase) | on the phone since 7b6efec |
| T80 #1 | Capture: the source under each tap, all source frames, row moves for 40 s after a turn (Debug) | on the phone since 64559ab |
| T87 #1 | Settings in our own parts (no stock list or controls) | on the phone since 77215ee |
| §66 / T88 #4-5 | Picker by gestures inside the home: sideways world, vertical fullness, nudges, dots + Tamam; still copies (frame rate) | on the phone since 77215ee |
| T87 #6 | The light reads his voice (strength 2.5, tunable in Geliştirici) | on the phone since 77215ee |
| §66 / T88 #7 / T90 | Empty home as a clock page: layouts A (Bant) and B (Başlığın yerinde), ink-aligned | on the phone since 972375d |
| T91 #7 / §67 | Voice light follows the voice (attack 0.05 s, release 0.22 s) | on the phone since 0af01e4 |
| T91 #5 | Picker: the page never moves | on the phone since 0af01e4 |
| T91 #4 | Picker: the bot's colours follow the finger | on the phone since 0af01e4 |
| T91 #6 / §67 | Picker: fullness step button at the lower left | on the phone since 0af01e4 |
| T91 #1 | Sample / blank / back to his data / erase work without a relaunch (rows take taps everywhere; home rebuilt on a new data set) | on the phone since 0af01e4 |
| T91 #2 | Geliştirici in our parts | on the phone since 0af01e4 |
| wood study | Light phase integrated (a fullness change never jumps the pattern) | on the phone since 77215ee |

## The placing tour, three versions (D59 #21; lead's ruling 2026-11-30)

Same `travel` spring in all three (k 102.7, c 17.84: the prototype's [.62 response, .12 bounce]); what differs is the choreography.

| Version | Per thing | Notes |
|---|---|---|
| Original skeleton (core.js before be6ead2, 11-29) | ≈ 3.5–4 s in a stack | two flights (to the stack's title, the bot opens it +140 ms, waits the stack 380 ms, then to the row), dwell travel × .85 = 527 ms, then 220 ms and the stack closes again |
| Prototype now (be6ead2, "tour under five seconds") | ≈ 1.0 s | one flight; scroll and stack opening run during it (stack at .45 of travel); flight resolves at rest (≈ 0.75–0.82 s); dwell 170 ms (240 last) |
| Native before (to 092de6d) | ≈ 1.33 s (1.85 with a scroll) | sequential: 0.12 s + stack 0.35 s or scroll 0.87 s, then the flight 0.69 s, dwell 0.17/0.24 s; the home and the bot moved in turns |
| Native now | ≈ 1.1 s; + ≈ 0.8 s at a closed stack | prototype overlap (the flight re-aims while the home moves); at a closed stack the bot stops at the title and opens it (beat 0.12 s); dwell 0.30–0.45 s seeded (+0.1 last), with a 0.1 s glance at the next target; bow × 0.6–1.3 and beside ±6 pt seeded per tour; more than 3 things: later stops no title stop, dwell 0.2 s; Reduce Motion: direct, no title stop, no variation. Simulator: 3 things (two into Waiting, one into a closed Thursday) ≈ 6 s from the stage closing to the bot home |

Constants: `Theme/NativeChoices.swift` (`NativeChoices.Tour`).
