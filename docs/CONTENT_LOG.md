# Content log: how Offload was built

A running list for future content about the project. Dated milestones, one line each, with a pointer to the evidence. Facts only, each with a source. Add a line at every milestone (published page, install, number, round). Origin: `docs/JOURNEY.md` #1 to #61 and the commits of 2026-11-30; his words in `docs/eren/`; decisions in `docs/decision_log.md`; run costs in `docs/runs.csv`.
Dates are 2026, month-day. Artifact links open the published pages. Timestamps in `git log` mix UTC (lead) and +03:00 (Mac session).

## Numbers worth quoting
| Number | Fact | Source |
|---|---|---|
| ~26 s to 0.7 to 1.4 s | Every AI call ended at about 26 s (timeout or 400) until the structured-output schema (23 optional fields, 5 unions) left the request; the last five calls on his phone took 0.7 to 1.4 s, all HTTP 200 | JOURNEY #24, #29; commit 33ee4cd; `ios/BUILD_LOG.md` (second live test) |
| 0.01 to 0.62 pt | Largest rect error of pops, strip card to pop and overview against the prototype's per-frame recordings; radius error 0.00 to 0.01 pt | `ios/reports/morph_engine.md` (table) |
| 1.2 to 1.8 pt | Work open and close backing against the recording; day plates 0.1 to 0.2 pt | `ios/reports/morph_engine.md` |
| 3.0 to 4.6 pt (FAIL), 0.65 to 1.73 pt (pass) | Group, day line and fixed entries against the recordings, against their own token spring; the lead ruled the gap a browser frame-timing artefact | `ios/reports/morph_engine.md` (ruling) |
| 0 ms | Hold before a staggered piece turns after a mid-flight reversal (before: up to 79 ms, 4.7 frames) | `ios/reports/morph_engine.md` (Mid-flight reversal) |
| 4.58, 2.85, 1.64 | Parity scores of the overview, the day line and past days | `ios/reports/motion_coverage.md` |
| 8341 leaves, 50 goldens, 12 motions | The token source and the references of the parity system | `docs/runs.csv` (native parity system row) |
| 118 / 118 | Kit tests after the catalog fix (2026-11-30) | commit 431fdff |
| 1.8 s | Silence that ends dictation | `ios/BUILD_LOG.md` (second live test) |
| 4.2 s | A placed thing's glow; 4 sentences: the assistant's longest reply | `ios/BUILD_LOG.md`; DL §51 |
| 14 worlds | Gallery of palettes on one page, round 2; round 3, 3b and 4 followed | commit ef3e704; `sketches/worlds/gallery.html` |
| 3 AI designs | The independent review weighed three designs and recommended one agent with tools | `docs/research/ai_architecture_review.md`; DL §54 |
| 26 s to about 1 s to 2.3 / 3.3 s | AI call time: every call ended at about 26 s; then 0.7 to 1.4 s per request; then the first two agent turns took about 2.3 s and 3.3 s with no errors (the last two figures were reported to the lead and are not written in the repo; the turn files are on the phone) | JOURNEY #24, #29, #38 |
| under 2 pt | Morph errors against the prototype recordings for row pop, strip card pop, overview, work backing and day plates (0.01 to 1.84 pt) | `ios/reports/morph_engine.md`; JOURNEY #34 |
| 79 ms to 0 | Hold before a staggered piece turns after a mid-flight reversal | commit e81d144; `ios/reports/morph_engine.md` |
| 184/108/48 to 150/74/14 pt | Bottom fade heights from the screen bottom, before and after | commit 2a52c5a; `ios/reports/bottom_fade_before_after.png`; `ios/reports/motion_coverage.md` |
| 358 to 370 pt | Share row width on a 402-pt phone | commit 8c02b17 and 9c99c7b; `ios/reports/motion_coverage.md` (T67 #1) |
| 56 to 67.2 pt | Bot size at rest (20 % larger); pop slot 40 to 48 | commit 5253fea |
| 35 / 11 / 24 | Visual items checked in A68: total, on the phone, not built | `docs/VISUAL_ITEMS.md` |
| 90 in 29 | Scenarios and families in the agent's scenario book (23 marked EREN DECIDES) | `docs/ai_scenarios.md`; commit e4a4945 |
| 6 to 10 | Calls counted by the meter across sample load, reinstall, reset and remove (his data hash unchanged) | commit ee202f1; `ios/scripts/meter_check.sh` |
| 118 / 118 | Kit tests after the rebuild files were restored | commit 3b96a8a |
| 154 | Values in which stone at fullness 0 equals today's tokens (the app does not change at stone(0)); 90 role-by-area colour pairs match bit for bit in the app | commit 77effa5; commit 1d46c6e; JOURNEY #48, #49 |
| 16 to 43 of 50 | States pixel-identical between two captures of the same build (compare.py 1238 of 1240 values equal) | commit be39947; JOURNEY #50 |
| 4.45 and 3.95 (limit 8) | p95 colour difference (CIELAB) of water's curved light in Metal against the GLSL, at fullness 0 and 1; a control at another time gives 13.8 | commit 021047e; `ios/scripts/light_parity.py`; JOURNEY #51 |
| 27 % to 13 % | The bot's width on the stage in the early sketches against now (the figures in the flow notes); at rest 56 to 67.2 pt, on the stage 1.5 times its rest size | `docs/handoff/README.md`; commits 5253fea, 7c9cdd4; JOURNEY #54 |
| 13 concepts, 4 developed | App icon round 1; round 2 tested 20 to 60 pt | commits 89b8cc4, 41097dd; JOURNEY #58 |
| 8 s, 0.9, 3.5 pt | The bot's line stays 8 s in view; the settle gain of the light; the moon's shift to its centroid (right; 2.9 up) | commits 96b5aa6, a21f90d, d0c9fa0; JOURNEY #59 |

## Timeline
| Date | Milestone | Evidence |
|---|---|---|
| 11-28 | First sketch: three home ideas in a borrowed look; rejected (no reference is a starting point) | JOURNEY #1: https://claude.ai/artifact/9PeysaXFinZd14yo1uYtm6 |
| 11-28 | Workbench: grouping, touch and talk prototypes; the surface was dropped, the parts kept | JOURNEY #2: https://claude.ai/artifact/MYnLGYDsUZRsbn7yQVTeqm |
| 11-28 | Directions round 1: structure first, then visual language | JOURNEY #3: https://claude.ai/artifact/UXd545jiUSbryf3EbPzNks |
| 11-28 | Whiteboard: everything side by side for dictated review; it became the review method | JOURNEY #4: https://claude.ai/artifact/GBRedk6DVNwKo3puD55MYA |
| 11-28/29 | The skeleton: one skeleton with switchable skins, four themes; one version, from Kil (§31, §32) | JOURNEY #5: https://claude.ai/artifact/Hc1JUGeA1jcatubMCWCfQb |
| 11-29 | Form study: seven greybox forms of one full day | JOURNEY #6: https://claude.ai/artifact/2YzMQBKFfVQ3eYCtNqanWs |
| 11-29 | Material study: six axes, four options each; Erik ve kayısı, the calendar leaf and Yıldız marks chosen (§34) | JOURNEY #7: https://claude.ai/artifact/BkWRCpj6swvb24h6v3F3wm |
| 11-29 | Group and work study: eight forms each; the box with a header, the week graph and the share in front (§35) | JOURNEY #8: https://claude.ai/artifact/C8zP5Z233JLo9CiuxJQZnU |
| 11-29 | Deadlines study: twelve ideas, none kept as drawn; his own slider idea won (§35) | JOURNEY #9: https://claude.ai/artifact/Wp2cq3Lv8UvHMCZvBzosEv |
| 11-29 | Material 2: highlight, day line, marks, mood slider (§36) | JOURNEY #10: https://claude.ai/artifact/LZ5cp3c5uH3rYcbBLt1byK |
| 11-29 | Light study: sea-floor light, six variants with research; the gentle swell was tuned (§36) | JOURNEY #11: https://claude.ai/artifact/E3rbof2MD4fzEAjX7Eg46a |
| 11-29 | Deadlines 2: six slidable prototypes; the Sıra form and an overview on tap (§37) | JOURNEY #12: https://claude.ai/artifact/98BgSM4C5VCQKyKUH14gc7 |
| 11-29 | Group and work 2: ten working prototypes; square-then-row by density, with morphs (§37) | JOURNEY #13: https://claude.ai/artifact/2GEybTWmgVF49bVZc2BBc6 |
| 11-29 | Material 3: three highlights, the day line that becomes a vertical schedule, the pile | JOURNEY #14: https://claude.ai/artifact/3KJeHccENPnU17tNYtqtK1 |
| 11-29 | Light and surface: the tuned light over six surface materials | JOURNEY #15: https://claude.ai/artifact/MuGE76JRwYw5MNiVSmrVdD |
| 11-29 | The one version of the skeleton: every decided part in one skin with one animation language | JOURNEY #16: https://claude.ai/artifact/Hc1JUGeA1jcatubMCWCfQb |
| 11-29 | Bot study: behaviour layers, reactions, activities, 14 situations, wardrobe and 8 ready bots | JOURNEY #17: https://claude.ai/artifact/YV6uA96xaXCfQQsSvtq436 |
| 11-29 | Review hub: one page for batch review (`docs/presentation_system.md`) | JOURNEY #18: https://claude.ai/artifact/SoBG7eKEqnQTG9Muo5VX8g |
| 11-29 | Pop study: audit of the pops and two finished designs | JOURNEY #19: https://claude.ai/artifact/QQwQ2TjzcdXLkKfRdrsmmB |
| 11-29 | Week sample under the deadline strip: none, A or B | JOURNEY #20: https://claude.ai/artifact/GPjb7eK1sN9sheqF2WGNHv |
| 11-29 | Skeleton frozen as v13: pops grow from the touched thing, the day bar slides, flicker fixed (passes 6 to 10, §48) | JOURNEY #21; `design/reference/prototype_v13.html`; run row "core pass 10" in `docs/runs.csv` |
| 11-29 | Parity system: one token source generates the Swift theme, goldens and motion data come from the frozen prototype, native captures are diffed against them (§48) | JOURNEY #22; commits 40a2f96, 93b34a3, d54a111, 141fc80, 38a69e1, 2efa6ca, a4a475a; screenshots `ios/reports/parity_step3.jpg` to `parity_step8.jpg`, `ios/reports/devices_step5.jpg`; reports `ios/reports/parity_step*.md`, `report_step9.md` |
| 11-29 | First install on his phone by cable (debug, Personal Team); the home dock removed | JOURNEY #23; commits 7e8ce25, 99f100f, 2ac50dc |
| 11-29 | The ~26 s AI finding and fix: schema out of the request, decoder checks the answer | JOURNEY #24; commits 33ee4cd, 051cfaf, ca1de85 |
| 11-30 | Turkish dictation works on his phone (DictationTranscriber fallback with asset download) | JOURNEY #25; commit a2a77bb |
| 11-30 | Overnight motion work: press squash and haptic on every tappable, Reduce Motion, work morph, bot rig, adaptive light | JOURNEY #26; commits 01ec0af, 67b1302, 4dad724, a8aef89, 3734a7e; `ios/reports/motion_coverage.md` |
| 11-30 | Placing tour: the bot takes each placed thing to its place and the thing glows | JOURNEY #27; commits b8f376a, 6b17e83, d8832a4, 2598f90 |
| 11-30 | His first live test: "yarın fizik ödevim var" understood, highlighted, added, with undo; a long utterance got only "Duydum" | JOURNEY #28; commits da7d9aa, 0807074; `docs/eren/2026-11-30_dictation_49_first_live_test.md` |
| 11-30 | His second live test: works; one text sometimes "anlamadım"; silence ends dictation; the home's two copies share state | JOURNEY #29; commit 66cd1a7; `docs/eren/2026-11-30_dictation_51_second_live_test.md` |
| 11-30 | The assistant opened up (§51): up to four short sentences, talk routes to it | JOURNEY #30; commits aa99389, d9d539b |
| 11-30 | Motion findings of dictation 53: one morphing work backing, placed glow as an ellipse, top fade | JOURNEY #31; commits bf9df09, bb0863e; `ios/reports/top_edge_mid_scroll.png` |
| 11-30 | Research: one character, optional name, worlds, a three-screen onboarding | JOURNEY #32; commit 9d11631; `docs/research/character_worlds.md` |
| 11-30 | Worlds sketch: four rooms under clay swiped on the skeleton's home | commit c156c37; `sketches/worlds/index.html`; shots `sketches/worlds/shots/` |
| 11-30 | Worlds round 2: a gallery of 14 worlds, each with its own mark palette | commit ef3e704; `sketches/worlds/gallery.html`; shots `sketches/worlds/shots2/` |
| 11-30 | He sends a sea-floor caustics photo; the light should imitate light through waves | `docs/eren/img/2026-11-30_sea_floor_caustics_reference.png`; commit ac579e0 |
| 11-30 | Worlds round 3: warmer Erik steps, reef mark palettes, curved light net; round 3b: rows for comparison, bolder steps | commits 0090d84, 1090908; `sketches/worlds/shots3/`, `round3.html` |
| 11-30 | Worlds round 4: container and plate treatments for the sea worlds (glass, foam, kelp) | commit 1eb9e79; `sketches/worlds/round4.html`; `sketches/worlds/shots4/` |
| 11-30 | Morph engine: one plate per thing on one spring; every case measured against the prototype recordings; error table | commits fc130d9, d0327f8; `ios/reports/morph_engine.md` |
| 11-30 | Staggered pieces turn at once mid-flight; the slow-motion measurement method | commit e81d144; `ios/reports/morph_engine.md` (Mid-flight reversal) |
| 11-30 | Overview becomes an ordinary pop; closes on a tap outside; UI test | commits 442817a, 4d486ae, 0e90729 |
| 11-30 | The home scrolls under the status bar and dissolves | commit ef759c8; `ios/reports/top_edge_mid_scroll.png` |
| 11-30 | Day bar scrub (press-hold and slide) and the bot carrying a moved thing | commits 83a1ed6, b21cc8b |
| 11-30 | Build stamp in the app (commit and build time in Tanılama) | commit a1e36f6 |
| 11-30 | He says the AI works like a command executor; stronger model while testing, intent rules (§53) | `docs/eren/2026-11-30_dictation_59_ai_freedom_motion_details_worlds.md`; commit 6504999 |
| 11-30 | He doubts the AI architecture; an independent review reads the code from zero and recommends one agent with tools; adopted as §54 | `docs/eren/2026-11-30_dictation_60_ai_architecture_doubt.md`; commits 36b1349, 673442f; `docs/research/ai_architecture_review.md` |
| 11-30 | Audit A62 and a fresh open pool (nothing he said may be lost) | `docs/eren/LEDGER.md` A62; `docs/POOL.md` |
| 11-30 | Worlds round 5: three materials (stone, water, wood) and a fullness slider; live morph between worlds | commit 0f62112; `sketches/worlds/round5.html`; shots `sketches/worlds/shots5/` (`live_morph_orman_to_tas.jpg`, `live_*_000/050/100.jpg`) |
| 11-30 | Scenario book: 90 cases in 29 families; his choices saved by the page | commits e4a4945, 820a3b8; `docs/ai_scenarios_tr.html` |
| 11-30 | The data folder wipe found and fixed; proof run with hash unchanged | commit ee202f1; `ios/scripts/meter_check.sh`; JOURNEY #37 |
| 11-30 | The agent rebuild lands: one agent with tools, developer log on the phone | commits df490f3, 2574585; JOURNEY #38 |
| 11-30 | Questioner and imaginer research for the AI system | commits 809b1b4, d2cb41c; `docs/research/ai_questions.md`; `docs/research/ai_imagination.md` |
| 11-30 | Bot reactions sketch: seven reactions on the plain ball, then round 2 with props, hands, presence | commits 0f6cf7a, 197576e; shots `sketches/bot_reactions/shots/` (14 contact sheets) |
| 11-30 | He asks whether his feedback was wasted; A68 pool check (35 items, 11 on the phone) | `docs/eren/LEDGER.md` T67, A68; `docs/VISUAL_ITEMS.md` |
| 11-30 | "None of the visual bugs are fixed"; the nine fixes install within the hour (17:40 to 18:25 +03:00) | `docs/eren/LEDGER.md` T69; `ios/reports/motion_coverage.md`; `ios/reports/bottom_fade_before_after.png`, `placed_glow_piece.png`, `top_edge_mid_scroll.png` |
| 11-30 | Relations study (three candidates), then round 2 with joined blocks | commits 40eeb60, d9c9e1f; shots `sketches/relations/shots/` (`old_*`, `r2_*`) |
| 11-30 | The light listens, thinks and settles on the phone for the first time | commit ea655ab (installed 18:51); JOURNEY #43 |
| 11-30 | He rules: no hands on the bot; nothing bends toward the viewer | `docs/decision_log.md` §58; `docs/eren/LEDGER.md` T73 |
| 11-30 | He asks for a user flow (onboarding, empty screen, settings) and for sound; flow and settings sketches in progress | `docs/eren/LEDGER.md` T74, T75 |
| 11-30 | Worlds go to the build: worlds.json, generated Swift, the curved light as a standalone shader; stone(0) equals today in 154 values; the handoff table starts | JOURNEY #48; commits 94d8775, 4565414, 77effa5, 3ac8503, e4dd455; `docs/handoff/` |
| 11-30 | Worlds steps 1 to 2 on the phone: every colour from the world, stone's fullness slider (developer Settings) | JOURNEY #49; commits 1d46c6e, 15d7364; `ios/reports/world_stone_0_050_100.png`; Mac folder `~/OffloadMedia/2026-11-30_2312_2424625/` file `01_home.mp4` (stone 0) |
| 11-30 | Capture determinism: 43 of 50 states identical between two captures | JOURNEY #50; commit be39947 |
| 11-30 | Water and its curved light in the app, checked against the GLSL (ΔE p95 4.45 and 3.95) | JOURNEY #51; commits 1e136a9, bce1f4c, 021047e; `ios/reports/world_water_0_100.png`, `ios/reports/world_water_curved_0_100.png`; media files `09_water_lagun.mp4`, `10_water_derin.mp4` |
| 11-30 | A change of world on one spring, two lights cross-fading | JOURNEY #52; commit cc5125b; `ios/reports/world_change_water_to_stone.png`; media file `08_world_change.mp4` |
| 11-30 | Bot reactions rounds 3 to 5: no hands, clouds, push-carry, a drawn laptop, a craft pass on the props | JOURNEY #53; commits f36a9ec, e887ee5, 7313934; shots `sketches/bot_reactions/shots/` (`kahve.jpg`, `laptop.jpg`, `buyutec.jpg`, `buyutec_vay.jpg`, `dusun.jpg`, `tasi.jpg`, `pairBulut.jpg`) |
| 11-30 | Relations round 2: three variants of joined blocks on the real home | JOURNEY #55; commit d9c9e1f; shots `sketches/relations/shots/r2_*` |
| 11-30 | First-run flow sketch: birth, world by swiping, naming, voice, first words, empty home | JOURNEY #56; commit cb547e4; shots `sketches/flow/shots/sheet_A.jpg` to `sheet_F.jpg` |
| 11-30 | Settings: the themed concept sketch, then rejected; the greybox skeleton, then approved | JOURNEY #57; commits 71dae7b, 2787792; shots `sketches/settings/shots/` and `sketches/settings/shots_skeleton/00_board_full.jpg` |
| 11-30 | App icon, thirteen concepts, then the rising bot | JOURNEY #58; commits 89b8cc4, 41097dd; `sketches/icon/shots/`, PNGs in `sketches/icon/export/` |
| 11-30 | The stage waits with the talk so far; its past shows days, times and rows; the line opens sideways and leaves after 8 s | JOURNEY #59; commits 4623eaa, 79d64ac, bd4a0c5, 96b5aa6; `ios/reports/stage_wait.png`, `stage_past_times.png`, `bot_line_from_bot.png`; media files `06_stage_canned.mp4`, `07_stage_wait.mp4` |
| 11-30 | Two-pile sign, nine-thing stack with squares, stage bot 1.5 times, marks on their centroid | JOURNEY #59; commits bc482dc, c0c753f, 7c9cdd4, d0c9fa0; `ios/reports/pile_signs_1_2_3.png`, `stack9_squares.png`, `stage_bot_1_5_ask.png`, `stage_bot_1_5_listen.png`, `marks_centroid_before_after.png`; media file `11_group_squares.mp4` |
| 11-30 | The tap-offset bug: a diagnosis build with a tap ring on his phone | JOURNEY #60; commits f9e32e8, e22a608 |
| 11-30 | Sound reaches the phone; the install a37125b at 23:46 +03:00 is the day's last | JOURNEY #61; commit a37125b; `ios/NEXT.md` |
| 11-30 | Recordings per install exist for the first time (simulator, 11 files); the Mac's media folder is listed in the log | commit d513caa; `ios/reports/media_log.md`; `ios/scripts/record_flows.sh` |

## Story beats
The turning points a viewer would care about, each with its evidence.
1. A borrowed look is rejected: no reference is a starting point (11-28). JOURNEY #1, #2.
2. One skeleton, many skins, then one version; the browser prototype is frozen as the reference. JOURNEY #5, #21; `design/reference/prototype_v13.html`.
3. The port to native is judged by a token source and numbers, not by eye. JOURNEY #22; `ios/reports/parity_step*.jpg`.
4. The AI answers took 26 s until the schema left the request. JOURNEY #24; commit 33ee4cd.
5. First live test on his phone: the look held, motion was the gap. JOURNEY #23, #28; `docs/eren/LEDGER.md` D49.
6. The morph he could not see became numbers under 2 pt. JOURNEY #34; `ios/reports/morph_engine.md`.
7. He was right about the architecture: the lead's two-path AI was replaced by one agent with tools after an independent review. JOURNEY #36, #38; `docs/research/ai_architecture_review.md`.
8. Honest: the lead broke the branch when the rebuild's deletions were swept into a dictation commit; restored the same hour. JOURNEY #38; commit 3b96a8a.
9. Honest: feedback piled up unbuilt (24 of 35 visual items not on the phone), he asked if it was wasted, and the process changed to per-item "on the phone since". JOURNEY #40, #41; `docs/VISUAL_ITEMS.md`.
10. Honest: the light had never listened since the port; it was fixed on the same day as the visual items. JOURNEY #43; commit ea655ab. The settle half (done, dropped, share, work, land) followed only in a21f90d (JOURNEY #59).
11. The method lesson, in his words: after the themed settings concept was rejected, "go back to skeleton form first" and "this app taught me that"; it became §59. JOURNEY #57; `docs/eren/LEDGER.md` D79 #13; `docs/decision_log.md` §59.
12. Honest: a whole concept was rejected, the settings pebble and drawer ("very bad", "absurd"), because the form step was skipped; the greybox restart was approved on the first pass. JOURNEY #57; `sketches/settings/index.html` against `sketches/settings/skeleton.html`; LEDGER D79 #10, D81 #1.
13. Hands on the bot were removed, reopened for one more try, drawn as clay mitts, and closed for good; the rule grew into "nothing bends toward the viewer", later also for entrances and exits. JOURNEY #53; DL §40, §57, §58, §60; LEDGER D70 #11, T73 #1, D81 #9.
14. The worlds went from his verdicts to the phone the same day, in five native steps with numbers (stone(0) equals today in 154 values; the curved light within ΔE p95 4.45 of the shader). JOURNEY #48 to #52; `ios/reports/motion_coverage.md` (Worlds 2 to 5).

## Still to capture
- Phone screen recordings: still none. The Mac's recordings (`ios/reports/media_log.md`, folder `~/OffloadMedia/2026-11-30_2312_2424625/`, 11 files for app 79d64ac) are from the simulator; the log says the phone itself is not recorded because only Eren drives it. Nothing for a37125b yet.
- Before and after pairs: bottom fade, marks centroid (`ios/reports/marks_centroid_before_after.png`) and the world change (`world_change_water_to_stone.png`) exist; the share row 358 to 370 and the bot 56 to 67.2 have numbers but no pair.
- The first agent turns: the 2.3 s and 3.3 s figures need the turn files from the phone (`Library/Application Support/Offload/devlog`), kept out of the repo because they hold his words; BUILD_LOG's "First live check" lists two turns, 2302 ms and 1825 + 1428 ms.
- A photo or recording of his live tests; only dictation transcripts exist (`docs/eren/`).
- Worlds 1 to 5 are on the phone in developer Settings; no recording of the real picker (it waits for the settings look). Bot reactions, relations, the first-run flow, settings and the icon are sketches: their shots folders are the only evidence.
- The curved light's cost on the device (GPU ms, hitches) and the 120 Hz frame times: unmeasured, waiting for his yes.
- The tap-offset bug: no devlog tap events yet; the story's ending (found or not) is open.
- Costs per run: `docs/runs.csv`; a total is not computed here.
