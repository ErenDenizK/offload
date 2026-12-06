# POOL: what is still open from Eren's messages

Every row belongs to a stage in `docs/ROUTE.md` (the plan, since 2026-12-06).

Rewritten 2026-11-30 after audit A62 (`docs/eren/LEDGER.md`), from D49 to D61; visual, motion, touch and bot rows extended to T67 by pool check A68; brought up to D70 to T83 on the evening of 2026-11-30: rows now on the phone per `ios/reports/motion_coverage.md` ("Eren's open visual items") are removed, rows from D70 to T83 that were missing are added. Open items only; done items are removed.
Source ids: D59#18 = dictation 59, row 18; A62-04 = audit row. Owner: Mac (native session), lead (cloud), Eren's taste, Eren to try.
Status: open = not started; IP = in progress; built = on the build, his hand or check pending; parked.
"his check" means built and measured on the simulator, but he has not reported on the phone. For what is on the phone see `ios/NEXT.md` and `ios/reports/motion_coverage.md`.

## AI system
| Item | Source | Owner | Status |
|---|---|---|---|
| One agent with tools that act (§54): live on his phone; his own free-tool test over many days is not read yet | D60#2, D60#5, A62-09 | lead | built (df490f3, 2574585), his check |
| His failed sentences as eval cases with fake things: "duşu dünden kaldır", burs formu shown as "geçti", mis-heard duplicate Duş, three actions in one breath ("arkadaşımla kahve") | D59#2, #3, #7, #8 | lead | IP |
| Fixed list vs deadlines: where things go, explained in the reply | D59#9 | lead | IP (rules in §53, to carry into the one prompt) |
| Model tiers: Sonnet while testing, Haiku after, supervisor idea; same cases on both | D61#7, D59#5 | lead | open (design doc) |
| Design doc v2 of the AI system by independent agents; prompts: what goes where, how each thing is input | D61#3, A62-06 | lead | IP |
| Questioner agent keeps asking (what can go wrong, gains and losses, what to measure, root causes) | D61#8, A62-12 | lead | IP (chains in `docs/research/ai_questions.md`; design doc v2 still to come) |
| Processes after the architecture: testing, logging, improvement by evidence | D60#5 | lead | IP |
| Re-test "anlamadım" and the talking assistant on the agent; evidence.json never read | D51#1, D51#5 | Eren to try | open |
| A turn is slow: he waits 4-5 s. Numbers from his phone's log first (requests per turn, time per request, the wait before the request), then one change; two Debug timestamps to be added | T101#3 | lead; Mac for the numbers | open (`docs/ROUTE.md` 1.1) |
| The 23 scenario items marked EREN DECIDES: the lead reads his choices from the page | D70#21, T66#1 | lead | open |

## Dictation
| Item | Source | Owner | Status |
|---|---|---|---|
| Silence ends dictation after 1.8 s: he has not reported | D51#3 | Eren to try | built |
| Long utterance with fillers no longer gives a bare "Duydum" | D49#5, T50#3 | Eren to try | built |
| Sounds mix with his music; the listen sound plays before the mic; the held sound | T75#1 | Eren to try | built (a37125b), his check: does his music keep playing |
| Taps land a few points low after a spoken talk | T80#1 | Mac, Eren to answer | open: diagnosis build (tap ring, devlog events) on the phone since 3d049c5; waits for his answer whether the ring is under his finger |

## Motion and morph
| Item | Source | Owner | Status |
|---|---|---|---|
| Morph engine: one plate per thing (fc130d9); work 1.2 to 1.8 pt, fixed entries 3 to 4 pt vs recordings | D54#3, D51#10, D53#4, D53#5, D53#6, D53#11, D53#14 | Mac | built, his check |
| Overview no longer locks the app | D54#5 | Mac | built (442817a, 4d486ae, 0e90729), his check |
| Top of screen fades under the status bar | D54#2, D53#10 | Mac | built (ef759c8), his check |
| Pops and strip pops tuned; carry; day bar slide with a finger | D51#8, D53#8, D59#16 | Mac | built (29dad13, b21cc8b, 83a1ed6), his check |
| Every other transformation: corners, colours, sizes, growth | A55-08, D51#15 | Mac | IP |
| Colours maybe pale | D51#13 | Eren's taste | parked |
| The light's response to his voice is not yet heard on the phone; the tilt reaction is not built | D64#5, A68-02 | Mac, Eren to try | built (ea655ab), his check |
| The light keeps one settle impulse at a time (the prototype keeps a ring of eight) | NEXT.md, a21f90d | Mac | open, small |
| The stage past's rows still wear the before-landing ring (the prototype shows the plain mark dot) | D70#19, 79d64ac | Mac | open, small |
| Device perf: 120 Hz holds in light, idle, scroll, strip. Pop open/close fixed and proven on the phone (48cf747). Open: one 30-40 ms frame at each pop open (briefed); tour, stage, live rig, finger scroll and fullness-slider drag not measured | NEXT.md, ROUTE 1.3, 1.3b | Mac | pop his check; rest open |
| Reduce Motion for a change of world (0.2 s dissolve) | a37125b | Mac, Eren to try | built, not run on a device |
| Six TEMP values awaiting tokens (bot line gap, held scale, touch haptic, long-press hold, pop bot still, a stale row comment) | motion_coverage TEMP table | lead | open |
| Relations between things (this, then that) shown in the picture: joined blocks, touching corners lose their roundness; variants a, b, c; model field `after` | T66#2, D70#18, T83#2 | lead; Eren's word on the variant | sketch (d9c9e1f), waits for his pick |

## Bot
| Item | Source | Owner | Status |
|---|---|---|---|
| Bot too fast, less smooth | D51#7 | Mac | IP (66cd1a7) |
| Gestures rebuilt in quality (coffee, computer, thinking, magnifier), only the best; round 5 sketch done, round 6 owed: props appear and leave naturally, never by lying down; the coffee pour must not come out of nothing | D56#2, D79#1 to #5, D81#8, D81#9 | lead | sketch (7313934); round 6 brief held, unsent |
| Presence: the bot does not stand out as in the first skeletons; rest rig proposal in numbers (float, squash, livelier gaze, rare idles, softer shadow) | T71#1 to #3, D70#16 | Mac, Eren's word | waits for his word on the sketch's "Varlık" section (`ios/reports/rest_rig.md`) |
| "What happened to the bot?" liveliness step by step; show him the earlier study | D54#9, D53#13, A55-06, D52#1 | lead | parked, with the Varlık answer |
| Bot greeting and general status on the stage; does the button always sit bottom right or move | D70#20 | lead; Eren | open, one question to Eren |
| Bot's reactions play when: a reaction system in the rig; the trigger for each is not decided | handoff table | lead, Mac | open (after round 6) |

## Controls and copy
| Item | Source | Owner | Status |
|---|---|---|---|
| Interaction map: what tap does, what press-and-hold does, across the app | D59#15, T67#2 | lead | open, no file yet |
| Sentences in a thing's pop are not good: copy pass with the header voice | D51#4 | lead | open |
| Settings: the look on the approved skeleton, in the app's own language; one variant with mixed squares and thin bars; build: entry on the stage's resting bar, the stage becomes settings, a short list with sub-pages (the long press stays) | D81#1 to #3, D79#10 to #13 | lead, then Mac | structure approved (§60, 2787792); look message held, unsent |
| The real world picker and fullness slider live in Settings, Ortam, and in onboarding | T72#3, T83#6 | Mac | waits for the settings look |

## Worlds and onboarding
| Item | Source | Owner | Status |
|---|---|---|---|
| Wood world: the olive end must go; a different third stop; the slider runs çam gölgesi to yosunlu orman | T72#2, T83#4 | lead (maker) | open, not handed over |
| Mark calibration per world (the moon, the star…); today's Erik has three mark pairs under the distance measure (0.047, 0.059, 0.065 against 0.07) | T72#1, D54#13, A55-11, §61 | lead; Eren's taste | open |
| The slider must read as a true continuous passage: check on the phone | T72#3 | Eren to try | built (Worlds step 2, 5), his check in the developer Settings |
| Curved light is the sea worlds' candidate; leave to user testing | D59#26, A62-07 | Eren's taste | on the phone since bce1f4c (developer Settings → Ortam → Su), his check |
| Purple and green worlds are half-done | A62-02 | lead (maker) | parked (superseded by the three materials) |
| Greys; forest shade with leaf shadows; sky theme (probably not) | D57#6, D57#7, A62-05, A62-08 | Eren's taste | parked |
| Character: personality, name, colour; never drops the assistant job | D52#1, D52#2 | Eren's taste | IP (sheet in prompt; five questions in research) |
| Name the bot, or ask his name | T74#3 | Eren's taste | open (sketch has three variants) |
| First-run flow: the bot is born, the room by swiping, naming, voice, first words; every animation crafted; a skeleton-form pass is owed | T74#2, T76#5, T83#3, T83#6, §59 | lead; Eren's word | sketch (cb547e4), he has not seen it |
| Empty home: the page grows into the app (concepts at 0, 1, 3, 8 things) | D64#14, T74#5 | lead; Eren's word | sketch (cb547e4) |
| Sound at the first run and at a world change (birth, settle) | T75#1 | lead; Eren's word | sketch, sound off by default; waits for his word |
| The world picker shown to users in a video or in onboarding | T72#4 | lead | open |
| App icon: the bot rising from the bottom edge on a plain ground; refinement (glance, taller eyes, a small in-plane tilt); the old eyes past the circle as one test; alternates per world in settings; asset catalog default, dark, tinted | D79#6 to #9, D81#6, D81#7, §60 | lead, then Mac | direction READY; refinement message held, unsent |
| Each world a real wow, not a tweak: confirm | D52#5 | Eren's taste | open |
| Widgets, and the Apple Developer Program | T74#4 | Eren | parked until he buys the membership |

## Logs, records and content
| Item | Source | Owner | Status |
|---|---|---|---|
| A screen recording per installed build, for content: simulator flows exist from 79d64ac (`ios/reports/media_log.md`, Mac folder `~/OffloadMedia`); the phone itself is not recorded | D61#6 | Mac | built for the simulator; nothing for a37125b |
| `docs/CONTENT_LOG.md` kept current at each milestone | D61#6, T75#2 | lead (cheap agent) | IP (updated 2026-11-30 evening) |
| Tracking list of designed-and-not-built work kept current | T82#2, T83#5 | lead | IP (`docs/handoff/README.md`) |
| His animation error list is awaited | T50#2 | Eren | waiting |
| Settings: a visible Claude key row outside Geliştirici (someone who chose "Sonra" in onboarding needs it) | flow whiteboard, step 6 | Mac, with settings native | open |
| On a weekend, "haftaya salı" is treated as two readings and the bot asks; is the coming week's Tuesday the plain reading (no question)? | evals 2026-12-06 (c04, n07) | lead, then Eren if it changes what he hears | open |
