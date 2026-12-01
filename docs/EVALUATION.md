# Evaluation: where Offload stands (2026-12-01, independent check)

Method: read STATE, POOL, handoff, ledger D49 to T83 (skimmed; rows spot-checked, not all ~400), decision log §51 to §61, NEXT, motion_coverage, reports, kit migration, review §6, scenarios, `git log`. Claims below are checked against files and commits; I ran no builds and saw no device. Confidence: **T** test, **M** measurement, **S** screenshot, **C** claim only.

## 1. Standing

The native app is far along and the motion is its strongest part: the home, pops, work, stacks, stage, tour, light, worlds 1 to 5 (in developer Settings) and one tool-using agent are built and installed (`0ac721c`, 2026-12-01 00:13), most of it checked against the prototype by numbers on the simulator. What is thin is the owner's side: nearly every row says "on the phone since X", which means installed, not tried by Eren. He has not reported on the last several installs, the agent has two live turns of evidence, and the only user-facing bug he reported last (taps land low, T80 #1) is not reproduced. The user flow (onboarding, empty home, real settings, world picker, icon) exists only as sketches, and the cloud lead holds three design messages unsent. The goal "a complete version, then user tests" (T74 #8) is two to four items from complete, but the phone has been idle waiting for him since 23:40.

## 2. Areas

| Area | On the phone (commit) | Built, not verified by Eren on the device | Designed, not built | Open | Conf. |
|---|---|---|---|---|---|
| AI agent | One agent, 9 acting tools, devlog, "bu yanlıştı" (`df490f3`, `2574585`, `c3e7563`, `969f2c0`); Sonnet 5.5 | Everything past two turns; "anlamadım" gone but never confirmed by him | Memory about him, notifications, Haiku switch, supervisor | 90 scenarios not run live; 23 EREN DECIDES unread; 73 old eval cases | T (kit tests), 2 live turns; rest C |
| Dictation | Turkish works (D49 #1); adaptive silence 1.8/3.0 s (`ed6dd74`); wait phase 2 s (`4623eaa`) | Silence end, filler utterances | none | Tap offset after talk (T80 #1) | M/C |
| Motion and morph | Pops, work, group, strip, day bar, tour, stage past, line, settle (`2bbf265`..`d0c9fa0`) | All of it; Worlds 5 Reduce Motion never run on a device | Relations (joined blocks) | Perf run (120 Hz, GPU ms, hitches) waits for his yes; 6 TEMP values | M (sim, rect err 0.3 to 1.8 pt), UITests; no device |
| Bot | Size 1.5x on stage (`7c9cdd4`), line sideways, 8 s exit | Light reacting to voice (`ea655ab`, "not yet heard") | Reactions round 6 (props, pour); presence/rest rig; naming | "Varlık" ruling; always bottom right or moving | S (sketches), M for sizes |
| Worlds | Stone fullness, water, curved light, change of world on one spring (`1d46c6e`..`cc5125b`), dev Settings only | Slider continuity; curved light | Wood (not handed over), mark calibration, real picker | Curved light GPU cost | M for colour (ΔE p95 4.45/3.95 vs GLSL, pinned uT, sim); cost unmeasured |
| Stage and talk | Column, past with days and times, wait phase, two-pile sign (`7d5468f`, `79d64ac`, `bc482dc`) | Taps after talk | none | Heard-row ring vs plain dot | T (StageWait, StageRoundTrip), S |
| Settings, onboarding, icon | Developer Settings only (devlog, worlds) | none | Settings look, flow, empty home, icon refinement (all sketches) | Entry point, bot name, wood | S (sketches); 3 messages unsent |
| Sound | Mixes with his audio, listen before mic, held (`a37125b`) | His music keeps playing | World-change and birth sounds | His check | C (sim only) |
| Records | STATE, POOL, handoff, ledger to T83, JOURNEY #61, media_log | n/a | Interaction map | Several records stale (section 4) | read, partly stale |

## 3. Risks, ranked

| # | Risk | Evidence |
|---|---|---|
| 1 | "On the phone" is read as "tested". About 35 rows say it; none is his report. The first four weeks of feedback came from installs he found "nothing new" in (T80 #1). | motion_coverage table header; POOL line 6 ("he has not reported on the phone"); STATE "Not yet read by anyone" |
| 2 | Agent quality is judged from two turns. T2 failed once (voice check rejected the first ask). The 90 scenarios and 73 old cases have not run against the live agent; Haiku comparison not done though production plan is Haiku (§56). | BUILD_LOG "First live check": "Sentences 2–5 were not said yet"; scenarios doc; `Evals/cases.jsonl` 73 lines in the old format that AGENT_MIGRATION says was replaced |
| 3 | Agent prompt weight. The review estimated a 3 to 5K cached prefix; the live write was 9132 tokens, and a second round read 20983. Prompt and tools are ~19 KB of text. §56 names context size a design constraint. | review §3 line 76; BUILD_LOG T1/T2; `agent_system.txt` 8.8 KB + `agent_tools.json` 10.3 KB |
| 4 | Tap-offset bug (T80 #1) not reproduced. StageRoundTripUITests passes; diagnosis build has been installed since `3d049c5` with no tap events logged, so the debug ring may never have been looked at. A later commit (`09757c6`: Feedback made after launch to stop a first-touch stall) may or may not touch it; nobody says. | motion_coverage row T80 #1; NEXT "Waiting on Eren"; BottomZoneUITests |
| 5 | Curved light cost unmeasured on a device; ships in the water world already. | motion_coverage Worlds 4 "not measured on the device yet"; `light_curved.glsl` header "not known until it is measured" |
| 6 | Everything waits on one person and nothing is queued for the idle native session. | NEXT "Idle until Eren tests"; STATE 7 waiting items |
| 7 | Evidence is simulator-only: pop bot held still because a blurred Canvas cost ~30 ms/frame on the simulator, "not measured on the phone"; a37125b sound and Reduce Motion "not run on a device". | rest_rig table; POOL Motion rows |
| 8 | Ledger rows with no trace in a commit: none found lost in the rows I checked. Weak spots: T74 #6 (bot size on stage, early numbers) is still "NEEDS HIS WORD" though T83 #1 said fine; T50 #2 (his animation error list) awaited; T74 #7 menus "DL note" has only a one-line trace. | handoff README line 14; POOL last table |

## 4. Contradictions and stale statements

| Where | What disagrees |
|---|---|
| STATE "Where things stand" vs `ios/NEXT.md` line 6 | STATE: phone at `a37125b`, "nothing pushed and not installed". NEXT: `0ac721c` installed 00:13. POOL line 6 also says `a37125b`. |
| `motion_coverage.md` line 67 | Header says phone has `fdd1ed6`; rows go to `d0c9fa0`. STATE admits it. |
| POOL "BottomZoneUITests failed often ... cause not found" vs NEXT "Resolved" | Cause found in `0ac721c` (Feedback's 235 ms lazy creation). |
| LEDGER line 279 | "D51 #12 Thursday icon off-centre: open; no trace". Fixed in `d0c9fa0`, on the phone per motion_coverage line 105. |
| `handoff/README.md` Worlds rows, "What the build needs" | Says app half steps 1 to 4 are to do; steps 1 to 5 are built (`1d46c6e`..`cc5125b`). Real picker is the only remainder. |
| `handoff/README.md` "Bot on the stage" | NEEDS HIS WORD, 13 %; native is 1.5x rest size after T83 #1 "fine". |
| `handoff/README.md` bot reactions "round 6 open" vs STATE "round 6 brief held, unsent" | Open means unstarted; the brief was never sent. |
| `decision_log.md` line 68 "Decided: Subtle Liquid Glass" vs T74 #7, DL line 830 | Later text says Liquid Glass was never used and will not be; the early decision is not marked superseded. |
| `motion_coverage.md` "Caught-word ground ... Not tried end to end: it needs a key" | A key has been live since `c3e7563`; stale. |
| Review §3 "3–5K cached prefix" vs BUILD_LOG 9132 | Estimate off by about 2x. |
| OPEN_FOR_EREN / STATE: "he has been through the page" vs POOL "23 items ... open, lead reads from the page" | Nobody has recorded his 23 choices; the expectation text still says "default (option A)". |

## 5. Only Eren can unblock (most first)

| # | Ask | Unblocks |
|---|---|---|
| 1 | Use the app on the phone for a few days with real free speech; answer "ring under your finger?" | Agent evidence, tap bug, 6+ checks at once |
| 2 | Yes to the device perf run | Curved light cost, 120 Hz, TEMP values |
| 3 | Ruling on "Varlık" (rest rig) | Bot presence, round 6 |
| 4 | Look at the flow sketch and pick relations variant a/b/c | Onboarding, empty home, `after` field |
| 5 | Confirm music keeps playing with ticks | Sound closed |
| 6 | Wood third stop, mark calibration | Third world |
| 7 | Apple Developer Program | Widgets, longer installs |

## 6. Next five (cheapest first)

1. Fix the stale lines in section 4 (30 minutes, docs only; one pass each by lead and Mac).
2. Send the three held design messages (bot round 6, icon, settings look); no new decisions needed.
3. Run the 90 scenarios (or the 40 mechanical capture, many, correction cases) against the live agent on Sonnet, then Haiku, with fake data; report pass rate and p50 latency (review §6 targets: 95 % capture, 3 s).
4. Measure and, if needed, trim the agent prompt (9k tokens) before the Haiku switch; log the measurement.
5. Ask Eren for one device session: perf run plus the tap ring plus the music check together, driven with his yes.
