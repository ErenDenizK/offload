# Content log: how Offload was built

A running list for future content about the project. Dated milestones, one line each, with a pointer to the evidence. Facts only, each with a source. Add a line at every milestone (published page, install, number, round). Origin: `docs/JOURNEY.md` #1 to #47 and the commits of 2026-11-30; his words in `docs/eren/`; decisions in `docs/decision_log.md`; run costs in `docs/runs.csv`.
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
10. Honest: the light had never listened since the port; it was fixed on the same day as the visual items. JOURNEY #43; commit ea655ab.

## Still to capture
- Phone screen recordings: none exist for any installed build (D61 #6 asked the Mac session to keep one per build). `ios/reports/media_log.md` was not found in the repo on 2026-11-30; the Mac's media log is expected there.
- Before and after pairs on the phone itself: one pair exists (`ios/reports/bottom_fade_before_after.png`; its source is not stated in the report); the share row 358 to 370 and the bot 56 to 67.2 have numbers but no pair.
- The first agent turns: the 2.3 s and 3.3 s figures need the turn files from the phone (`Library/Application Support/Offload/devlog`), kept out of the repo because they hold his words.
- A photo or recording of his live tests; only dictation transcripts exist (`docs/eren/`).
- Worlds, bot reactions and relations are sketches; there is no native build, so the shots folders are the only evidence.
- Costs per run: `docs/runs.csv`; a total is not computed here.
