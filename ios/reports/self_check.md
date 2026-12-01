# Self-check, 2026-12-01 (records against code)

A read-only Sonnet sub-agent walked ios/reports/motion_coverage.md, ios/NEXT.md, docs/handoff/README.md and docs/POOL.md
against the Swift/Metal code, the UI tests and ios/reports/ at 997c7f3. Nothing was changed by it.
Checked by the build session afterwards: one finding was wrong (marked below).

## 1. Claimed on the phone, code found but no test or picture as evidence

| Item | Ledger | Code | Evidence |
|---|---|---|---|
| Sound mixes with his music; listen sound; held sound | T75#1 | AppleSpeechEngine.swift, Feedback.swift, AppModel.swift | none (his check on the phone) |
| Reduce Motion: change of world dissolves | Worlds 5 | AppModel.swift (changeWorld) | none |
| Light gathers where a thing settles | Light settle | LightInputs.swift, LightView.swift | none |
| Light answers his voice | D64#5 / A68-02 | LightInputs.swift, NativeChoices.Light | none (voice not yet heard) |
| Marks do not tilt on press-and-hold | D59#18 | Theme/Press.swift | none |
| Work open: no text or leaf flash | D59#12 | WorkView.swift MorphPlate | morph_engine.md numbers only |
| Share line fades on close | D59#13 | not found by the string grep (localized) | none |
| Shared texts travel as one element | D59#14 | PopHost / HomeWithPop MorphPlate | morph_engine.md only |
| Tap: bot first, sentence, options staggered | D59#20 | PopHost.swift, NativeChoices.popArriveAt / popMenuAfterSay | none |
| Bot always on top | T67#2 / A68-01 | not traced to a z-order line | none |
| Group close: children behind the header | D59#19 | NativeChoices.groupMaskSlack | none |
| Bot roaming, seeded tour | D59#21 | HomeView.swift SeededRandom, NativeChoices.Tour | timing in prose only |
| Changes shown only after the talk ends | D64#15 / A68-04 | AppModel.swift, HomeView.swift | none |
| "bu yanlıştı" mark (Debug) | POOL | DevLog.swift, HomeView.swift | none |
| Strip card to pop: leaf digits change size | D70#2 | no clear hit | none |
| T80#1 diagnosis build | T80#1 | event-tap at HomeView.swift:190; **the agent found no ring: wrong.** The ring is HomeView.swift:198 (14 pt white circle, 1.2 s, Debug) | StageRoundTripUITests does not reproduce the bug |

Code and evidence both present: T67#1, D64#2, D81 A and B, D70#1, D70#3 wait, T76#4, D51#11, D51#12, T80#3, Worlds 2-5,
stage past times, first touch, stage bot 1.5x.

Gone from code but still named in motion_coverage: `StripView.scrubHold` (D70#1 removed the hold) and the TEMP
`BotLineView.lineAboveBot` (T76#4 replaced it with `lineToBot`).

## 2. TEMP or native choice without a ledger id

| file:line | Name / value | Missing |
|---|---|---|
| Home/HomeScreen.swift:23 | bot long press opens Settings, TEMP | id |
| Theme/Press.swift:9, 11 | long press TEMP; holdDuration 0.5 | id |
| Theme/Press.swift:25 | touch-down selection haptic, TEMP | id |
| Pop/PopHost.swift:257, 273 | pop bot held still, TEMP (liveBot / -popBotLive) | id |
| Views/HomeView.swift:452-453 | heldScale 0.35, TEMP | id |
| Home/Row.swift:3 | "TEMP sample" (stale wording, no value) | id or remove |
| Theme/NativeChoices.swift:35-49 | Light voiceFloorDB, voiceSpanDB, levelRise, levelFall, listenFloor, listenEase, thinkEase, touchGain | id (D64#5 / A68-02 appear only in motion_coverage) |
| AppModel.swift:446-448 | silenceEnd 1.8, silenceEndUnfinished 3.0, finishedMinWords 4 | D51#3 (in POOL) not in the comment |
| Views/HomeView.swift:445 | landedAt 0.02 | id |
| Views/HomeView.swift:456 | carry as a rigid follower | id (records cite SYSTEMS.md:83) |
| Home/HomeScreen.swift:106 | scroll runs under the status bar, native choice | id |
| Pop/PopHost.swift:131 | arriveAt, native choice | id (D59#20 is on line 134) |

## 3. Stale records

| Where | Why |
|---|---|
| ios/NEXT.md, phone and date | fixed in this commit (phone 997c7f3, 12:54) |
| ios/NEXT.md, small opens | missing D70#19 (stage past rows still wear the before-landing ring), which POOL lists |
| ios/NEXT.md vs docs/POOL.md:43 | NEXT says BottomZoneUITests resolved; POOL still says open |
| ios/NEXT.md, "design/reports/perf/" | the folder does not exist yet (a target, fine) |
| docs/POOL.md:6 | says the phone has a37125b; it has 997c7f3 |
| docs/POOL.md:~38 | "Six TEMP values": the code has about seven TEMP sites now, and the bot-line gap one is gone |
| ios/reports/motion_coverage.md:67 | said fdd1ed6; fixed in this commit |
| motion_coverage, "Needs the phone" rows | still describe scrubHold as live |
| docs/handoff/README.md, "Bot on the stage" | NEEDS HIS WORD at 13 %, but the code ships 1.5x (D81) |

The docs/ rows are for the lead (this session does not edit docs/). The ios/ rows other than the phone line are left for
a small cleanup pass when the lead orders it.
