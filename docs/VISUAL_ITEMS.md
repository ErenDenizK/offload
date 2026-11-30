# Visual, motion, touch and bot items (pool check A68)

Checked 2026-11-30 against `git log --since=2026-11-29 -- ios/Offload ios/reports`, `ios/reports/motion_coverage.md`, `ios/reports/morph_engine.md`, `ios/BUILD_LOG.md` and the code. Installs, in order: e363875, 328d0b8 (unproven), f3b3fef, f5d6b88, ec97c24; commits after ec97c24 (ec3168d, 2574585, e2434eb, ...) are not on the phone, and none of them touches these items.

- Total items: **35**
- On phone (built and installed): **11**
- Not yet built: **24** (QUEUED 19, UNASSIGNED 5, LOST 0)

Answer to "are my feedbacks wasted?": no ledger row is lost, but only the items he gave early were built. Everything from D59 on (inner morphs, flashes, press tilt, bot order, bot size) is recorded and not built; the pool file stopped at D61, so D64, T66 and T67 were missing from it until now.

States: ON PHONE = commit is inside an install. QUEUED = recorded and owned, no commit (sketch-only work counts here). UNASSIGNED = no owner and no pool line. Times said = number of his messages that raise it.

| # | Item | First said | Times | State | Evidence | Owner | Still missing |
|---|---|---|---|---|---|---|---|
| 1 | Worlds: palettes, light, containers per world, area marks follow the world | D52#3 | 6 | QUEUED | Sketch only: rounds ef3e704, 0090d84, 1090908, 1eb9e79 (sketches/worlds); no Swift file | maker, lead | His verdict on round 4; purple and green half-done; native port not started |
| 2 | Bot reaction set (coffee, computer, thinking, magnifier) and the bot design plan, never shown to him | D53#13 | 5 | QUEUED | Sketch 0f6cf7a (sketches/bot_reactions, seven reactions) exists; native only the rig's nod and settle (764a4df, on phone e363875); D64#21: he has seen no feedback | lead | Show him the sketch and get his verdict; then one gesture at a time natively; POOL said 'not started' (stale) |
| 3 | Morph engine: work, groups, pops, strip cards, fixed entries, return motion | D51#10 | 4 | ON PHONE | fc130d9 (e363875), d0327f8 and 29dad13 (328d0b8); morph_engine.md: pop 0.28 pt, strip 0.01 to 0.52 pt; D59#11 'morphs are generally right' | Mac | Fixed entries 3.0 to 4.1 pt and group 3.5 to 4.9 pt vs recordings (FAIL rows); other transformations (A55-08) |
| 4 | Bot moves first, arrives, speaks, then the options appear (above or below) | D53#12 | 3 | QUEUED | No commit; motion_coverage.md only says 'the bot beside the sentence, never behind the choices' | Mac | Pop sequence bot, then line, then options; the above/below choice |
| 5 | Texts shared by strip card and pop (and calendar, repeated items) travel; nothing vanishes | D53#14 | 3 | QUEUED | No commit for the general case; only fixed entries morph (T67#2); morph_engine case 7 FAILs 3 to 4 pt | Mac | Matched inner elements in the engine (D59#14) |
| 6 | Placing shows where the thing went (bot flight, row flight, tour from a pop) | D49#3 | 2 | ON PHONE | b8f376a, 6b17e83 (e363875), 66cd1a7; motion_coverage placing tour built | Mac | His check |
| 7 | Bottom blurred zone swallows taps; may start too high, too dark | D49#4 | 2 | QUEUED | No fix in git; 0e90729 only hides blurred copies from accessibility | Mac | Hit-testing under the fade; measure its height vs prototype (D64#3) |
| 8 | Geri al sits fixed and never leaves; message boxes position | D51#11 | 2 | QUEUED | HomeView.swift:376 shows it while canUndo, no timer; commit 9bd73fa only re-lays on settle | Mac | Fade and leave as the prototype; box positions |
| 9 | Onboarding as a full-screen scene, pages as worlds | D52#4 | 2 | QUEUED | Research only (docs/research/character_worlds.md); no sketch or Swift | lead | Native later; Eren's taste on wow (D52#5) |
| 10 | Top of screen fades under the status bar (scrolling) | D53#10 | 2 | ON PHONE | ef759c8 and bf9df09 (e363875); ios/reports/top_edge_mid_scroll.png; D64#2: scroll case is fixed | Mac | His check only |
| 11 | Placed highlight (the 'I did this' glow) | D53#9 | 2 | ON PHONE | bf9df09 (e363875); D54#4: he likes it | Mac | None |
| 12 | Deadline overview locks the app | D54#5 | 2 | ON PHONE | 442817a (f5d6b88), 4d486ae and 0e90729 (e363875); D64#1: he confirms it is fixed | Mac | None |
| 13 | Day bar: press, hold and slide across the days | D54#7 | 2 | ON PHONE | 83a1ed6 (f5d6b88); D59#16 said not yet on his build | Mac | His check |
| 14 | Work opens: calendar-leaf text flashes, black flash | D59#12 | 2 | QUEUED | No commit; absent from motion_coverage.md and morph_engine.md | Mac | Find and remove the flash |
| 15 | Share line fades on close and its underline stays (text arrivals have a clear motion) | D59#13 | 2 | QUEUED | No commit; motion_coverage: words on stage 'partial' | Mac | Own fade for the share line; text arrivals |
| 16 | Press and hold tilts and skews the left marks (star, moon) | D59#18 | 2 | QUEUED | No commit; a8aef89 added the mark squash 1.08 x .84 (Marks.pressScale) which is what is on the phone | Mac | Upright mark, press feedback on the plate |
| 17 | Bot looks small, make it bigger | D64#4 | 2 | QUEUED | No commit; HomeView.swift:179 still Tokens.Surfaces.bot.size | Mac, lead | Mac reports size vs prototype; lead proposes a size |
| 18 | Thursday's left icon off-centre | D51#12 | 1 | QUEUED | No commit, no trace in reports | Mac | Centre it |
| 19 | Colours maybe pale | D51#13 | 1 | QUEUED | Parked, Eren's taste | Eren | Tune with use |
| 20 | Gear removed, long press on the bot | D51#14 | 1 | ON PHONE | 66cd1a7 (e363875) | Mac | None |
| 21 | Bot speed and smoothness | D51#7 | 1 | ON PHONE | 66cd1a7 (e363875), 36d3a65 (f5d6b88) | Mac | His check |
| 22 | Group close is the mirror of open | D53#11 | 1 | ON PHONE | fc130d9: vs stack rule 0.65 to 1.54 pt pass | Mac | His check |
| 23 | Work colours: light purple compact, dark expanded, no snap on return | D53#5 | 1 | ON PHONE | bf9df09, fc130d9 (e363875) | Mac | His check |
| 24 | Carry: pick up, hold, carry | D53#8 | 1 | ON PHONE | b21cc8b (f5d6b88) | Mac | His check |
| 25 | Bot roaming less scripted: different route and line each time | D59#10 | 1 | QUEUED | No commit (D59#21 same message) | Mac, lead | Variation rules; compare with the prototype tour |
| 26 | Interaction map: what tap and press-and-hold do across the app | D59#15 | 1 | QUEUED | No file exists; he raises touch again in T67 | lead | Write the map, then fix against it |
| 27 | Placed highlight misbehaves on rows inside Önümüzde and Yarın stacks | D59#17 | 1 | QUEUED | No commit (ec3168d, after ec97c24, only re-lays the list) | Mac | Fix for stack rows |
| 28 | Bekleyenler close passes behind the header | D59#19 | 1 | QUEUED | No commit | Mac | Children behind the header |
| 29 | Empty state: own layout or ghost props that shift as things arrive | D64#14 | 1 | UNASSIGNED | Ledger says 'POOL (Motion/Design)'; not in POOL.md | none | Design study |
| 30 | Rule: things move, menus open and vanish only after the talk, when the bot starts work | D64#15 | 1 | UNASSIGNED | Ledger names Mac; not in POOL.md; tour (b8f376a) is only partly this | none | Write the rule, check the flows |
| 31 | Top bar: dim and blur of pops and sheets must cover the status bar too (one root rule) | D64#2 | 1 | QUEUED | No commit; ledger D64#2 names Mac; he asks if it is fixed case by case; with D53#10 and D54#2 the top is said 3 times | Mac | Every full-screen layer covers the whole screen |
| 32 | Background that reacts to gyro, touch and his voice | D64#5 | 1 | UNASSIGNED | Ledger says 'POOL (Motion)' but POOL.md has no such line; Listen uniforms exist, nothing else | none | Pool entry, owner, study |
| 33 | Relations between things (this, then that) shown in the picture, not as notes | T66#2 | 1 | UNASSIGNED | Ledger says 'POOL (Design)'; not in POOL.md | none | Design study before any model field |
| 34 | NEW BUG: share row 'Literatür özeti' narrower than the other rows | T67#1 | 1 | QUEUED | No commit; ledger names Mac 'first after the live check' | Mac | Fix width (WorkView share) |
| 35 | Bot always on top (meaning unclear: above pops, or kept high on the screen) | T67#2 | 1 | UNASSIGNED | Said only as a fragment in T67; no earlier row; not in POOL | none | Ask Eren one question, then assign |
