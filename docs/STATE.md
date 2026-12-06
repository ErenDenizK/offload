# State — handoff for the lead after a context compaction

## READ THIS FIRST (rewritten 2026-11-30, late evening, after dictations 59 to 81 and T83)

Eren tests on his phone and gives feedback in dictations. Short, glanceable
Turkish; do not ask him simple questions (work_system: "Do not ask Eren what
the sessions can decide"). Decisions that are his wait in OPEN_FOR_EREN.md.
He said of the design work: "it is yours, as long as it is not forgotten" (T83 #5).

### The one goal now
**Since 2026-12-06 the plan is `docs/ROUTE.md` (stages, gates, what waits for him). Read it before the paragraph below; every surface and menu is in `docs/SCREENS.md`.** Correction to the text below: settings and the world picker ARE native (in the app's own controls, on the phone since 0af01e4). Ledger is at T101, decision log at §68. The Mac session is reachable by message and holds installs until Eren tells it himself. The Eatmap lead's session id is session_01GwfTHSQnUobc2oMcf29nvp since 2026-12-06 (the older ...RnYtYK2RQAQqfScT1 is dead); the two projects share the Mac under `docs/playbook/10_shared_brain.md`.

A complete version of the app, then user tests (T74 #8); after that, improve
every aspect from those tests. "Complete" means: the agent works on the phone,
the motion matches the frozen prototype and his visual items, and the user
flow (onboarding, empty screen, settings) exists. The native side is idle
until he tests (lead, 23:40); the cloud lead keeps the design studies and the
handoff moving. He likes where the app is going (D70 #23).

### Who does what
- THIS cloud session = lead. Orchestrates; owns docs/, design/, sketches/
  (the frozen skeleton stays frozen), ios/OffloadCore and ios/OffloadKit
  (including the agent). Cheap agents keep the records (JOURNEY, CONTENT_LOG,
  STATE, POOL, runs.csv). Swift 6.0.3 at /opt/swift/usr/bin (may vanish if the
  container is replaced: reinstall from download.swift.org).
- MAC session = native builder (Opus). Owns ios/Offload/ (not Generated/),
  ios/scripts/, ios/reports/, ios/BUILD_LOG.md, ios/NEXT.md and every install
  on his phone (ios/scripts/install_phone.sh; NO_LAUNCH=1 installs without
  opening the app). Reach it ONLY with mcp__claude-code-remote__send_message,
  session_id session_01GwfTHT8RGDLS5ArApizmPP. Brief: ios/PORT_BRIEF.md. It
  must not drive his phone while he tests (D49 #6).
- Branch rules: claude/affectionate-pasteur-sbr1kx only; every agent works in
  its own git worktree, never the main checkout (finished agents' worktrees
  are removed at the start of the next agent's run); git pull --no-rebase
  before push; never force, rebase or reset; a conflict means stop and
  message. Commit trailers: both Co-Authored-By lines + Claude-Session line.
  Before pushing generated or kit code run `python3 design/test_design.py`
  and `swift build`.

### Where things stand
- On the phone: see `ios/NEXT.md` for the exact install (the one file that is kept
  current for this). Per item with "on the phone since <commit>":
  ios/reports/motion_coverage.md, "Eren's open visual items" (the one source).
  That table's own header line still names fdd1ed6 as the installed commit:
  it is stale; trust the rows and NEXT.md.
- Arrived since the nine visual fixes: stage column, wait phase and past
  (days, times, heard rows); the bot's line sideways and leaving after 8 s;
  two-pile sign; a pop that keeps its touches; squares in open stacks; stage
  bot 1.5 times; the light settling on events; marks on their centroid;
  sound mixing with his music; Worlds 1 to 5 in the developer Settings (stone
  slider, water, the curved light with ΔE p95 4.45 / 3.95 against the GLSL,
  a change of world on one spring). The real world picker is not in the app.
- AI (DL §54 to §56): ONE agent with tools that act (add, edit, move, close,
  close_work, drop, restore, not_today), live on his phone, Sonnet 5.5 while
  testing, Haiku 5.5 later, measured on the same cases. A developer log on the
  phone keeps every request and turn (never in the repo). Not yet read by
  anyone: his free-tool test over many days; "anlamadım" is gone with the old
  path but was never confirmed by him. The scenario book (90 cases,
  docs/ai_scenarios.md) is expectations, not prompt rules. Notifications and
  durable memory are NOT built.
- Worlds (DL §57, §61): stone and water are handed to the build
  (docs/handoff/WORLDS.md); wood is not finished and is not handed over.
- Design studies, sketches only: bot reactions (rounds 1 to 5, no hands, no
  bending toward the viewer, DL §58; round 6 owed), relations (joined blocks,
  three variants), the first-run flow and empty home, the settings skeleton
  (structure approved, DL §60; look not drawn), the app icon (direction
  chosen, refinement open), sound in the flow. Every row and its state:
  docs/handoff/README.md, the tracking list.

**What the cloud lead holds, unsent:**
Three design messages are held, not yet sent to the design agents:
(1) bot props' entrances and exits and the coffee pour that comes out of
nothing (D81 #8, #9; round 6), (2) icon refinement (D81 #6, #7), (3) the
settings look on the approved skeleton (D81 #1 to #3, one variant with mixed
squares and bars). Send them, then show him the result, not the plan.

### Working rules that must not drift
- Nothing he says is lost: every message archived verbatim in docs/eren/,
  traced in docs/eren/LEDGER.md (to T83), open items in docs/POOL.md and
  docs/handoff/README.md. Re-read against the decision log before each round.
- Every install report lists his open visual items one by one with the state
  "on the phone since <commit>" (T69). Repeating himself is a failure.
- Skeleton form first for any new surface (DL §59): plain structure, no
  theme, cheap directions, then the look. Nothing is added to the home for
  settings.
- No z-axis tilt or bend of any element, also not for entrances and exits
  (DL §58, §60); no hands on the bot; no accessory. Elements squash, stretch,
  slide, turn in the plane.
- Expectations before prompt rules: write the behaviour as a scenario first;
  principles in the prompt, never rules that quote one of his sentences (§55).
- Feeling first: relief; no guilt, praise, red, streaks, exclamation marks.
- Everything bound to one system, nothing hard-coded (D51 #15); judge motion
  by numbers against the prototype's recordings (§52); native choices live in
  Theme/NativeChoices.swift with their ledger ids.
- Dark only, flat clay; worlds stay inside the clay language (§52, §57).
- Dictation never through the iPhone keyboard (§42). The API key is never in
  the repo, logs or messages (§50). Fake data only in the repo.
- Pops: design A; no close mark; tap outside closes. Week: the Sıra day bar.

### Open questions for Eren (ask one at a time; do not nag)

**What waits for Eren** (one at a time; the Mac and the lead do not nag):
1. The ring answer for the tap-offset bug (T80 #1): is the debug ring under
   his finger when a tap lands low? The diagnosis build has been on the phone
   since 3d049c5; no tap events are in his devlog yet.
2. His yes for the device perf run (120 Hz, curved light GPU ms, hitches); it
   drives his phone, so it only happens on his yes.
3. His word on the bot "Varlık" section (rest rig proposal, ios/reports/
   rest_rig.md; no change until he rules).
4. Relations: variant a, b or c (sketches/relations; he said in T83 he may not
   have seen it).
5. The first-run flow and empty home (sketches/flow; he has not seen them,
   T83 #3).
6. Wood world (its third stop; the olive end was rejected, T72 #2) and the
   mark calibration per world (T72 #1; three mark pairs in today's Erik are
   closer than the measure allows, DL §61).
7. His check that his music keeps playing when a tick sounds (a37125b).
Also open as taste calls: naming the bot or asking his name (T74 #3), bot
always bottom right or moving (D70 #20), where the settings entry lives
beyond the approved structure, Apple Developer Program (widgets wait for it).

More taste calls wait in OPEN_FOR_EREN.md: the 23 scenario items marked
EREN DECIDES (he has been through the page; the lead reads his choices from
it, T66 #1); header sentences (docs/research/header_voice.md); `main` branch.

### Records map
- His words: docs/eren/ (verbatim files), docs/eren/LEDGER.md (to T83).
- Decisions: docs/decision_log.md (to §61). Open items: docs/POOL.md,
  docs/handoff/README.md (what is designed and not built),
  docs/VISUAL_ITEMS.md (points at motion_coverage's table), docs/OPEN_FOR_EREN.md.
- The story: docs/JOURNEY.md (#1 to #61), docs/CONTENT_LOG.md (dated
  milestones, numbers, story beats, what is still to capture), docs/runs.csv.
- Native side: ios/NEXT.md (where the Mac stands), ios/BUILD_LOG.md,
  ios/reports/ (morph_engine.md, motion_coverage.md, rest_rig.md,
  media_log.md, parity steps, png evidence). Recordings per install are on
  the Mac under ~/OffloadMedia (outside the repo).
- AI: docs/research/ai_architecture_review.md, ai_questions.md,
  ai_imagination.md, docs/ai_scenarios.md.
- Design studies: sketches/worlds, bot_reactions, relations, flow, settings,
  icon.

---
(older handoff notes follow; the section above wins where they differ)

## READ FIRST AFTER COMPACTION
PHONE: Offload is installed on Eren's iPhone (Debug, Personal Team = expires in 7 days, bundle id com.erendenizk.offload passed on the xcodebuild command line; he asked the Mac session directly). Port steps 0–9 done (home, light, springs, pops with full menus, work, groups, stage look, perf pass on simulator). Mac now: StageView → StageLook with design/fixtures/stage.json + Tokens.Stage/Ring/Sound/Haptic, then remaining surfaces (day line open, overview, past, empty day, date question/proposal look, Settings), the real app flow through kit Session, and the port-forgets checklist; ONE report at the end. Token discipline rules in work_system (Sonnet/Haiku for mechanical work; fresh pointed agents; batch asks; few short lead turns). Cloud: nothing running.
PORT STATUS (newer): Mac finished steps 5 (home springs; strip within 3.1 % of the recording) and 6 (pops as shared element; card offsets ≤ 0.5 pt; reports ios/reports/parity_step5/6). Lead's rulings sent: goldens' menus are right → kit's Home.choices grows (cloud agent a41e191ae0d677949: full menus + sub-menus mapped to core ops, pop sentence parts fact/request, pop metric tokens); Mac next: sub-menu surface (TEMP data until the API lands), share band in pop head, the light field's [3,−2] shift (shader coordinate origin), then step 7 (work, groups); report after step 7. When the kit agent returns: verify, commit, message Mac with the API. Goldens now at fixed light time 0 (deterministic).
PORT STATUS: Mac session finished steps 0–4 (home from fixtures through the core, strip + day bar on one position, rows in every state, closed groups/work, Metal light + surface). Reports: ios/reports/parity_step3a/3/4.md + .jpg. Layout within ±3 pt; colour cannot pass until goldens carry a fixed light time. Lead's review sent (strip bleed/third card, two-line card titles, Hepsi sub line, bottom fade + still bot, global [3,-4] offset cause, 'Dün n şey kapandı'); it then does step 5 (home springs) and reports; must NOT start step 6 (pops) before the lead's next review. Cloud running: ad136ab408a7c11e4 (deterministic light time in manifest + re-capture; pick→pickedFor in fixtures; Tokens.Background). When it returns: verify, commit, message Mac to re-compare. Core now state v2 with pickedFor (91 tests); kit 110.
NEWEST: the cloud container restarted once (older subagents can no longer be messaged; spawn fresh ones; /opt/swift survived). Mac session (Auto mode, kept awake) finished port steps 0–2 (Style, Plate, Marks, Leaf, Gallery, ReferenceView, capture_sim.sh) and is on step 3 with TEMP sample data + writing ios/scripts/compare.swift (no Pillow/NumPy installs: told to port compare.py to Swift/ImageIO). Running in cloud: fixtures + small-leaf fonts + reference state driver (opus a3bd717ad8533a066 → design/fixtures/, design/reference/state_driver.js); when it returns: verify, commit, message the Mac session to swap TEMP data for fixtures. Kit stage 2 done (trace log, evals: 110 tests; `swift run Evals`, `--live` with key from env only). DL §50: API key never in repo (public), entered by Eren in app Settings. Open question to Eren: highlight ground always apricot or the area's colour.
LATEST (parity system done; port brief delivered): reach the Mac session with mcp__claude-code-remote__send_message session_id session_01GwfTHT8RGDLS5ArApizmPP (Eren approved cross-session reach; the SendMessage bridge address is refused). ios/PORT_BRIEF.md delivered to it: it builds native surfaces steps 0–3 and reports compare numbers, then waits for the lead's review. Skeleton FROZEN at v13 (reference: design/reference/prototype_v13.html). Parity system: design/ (tokens.json, generate.py → ios/Offload/Offload/Generated/Tokens.swift, capture.js, compare.py, test_design.py), docs/design_spec.md, docs/native_parity.md, docs/port_dossier.md (lead rulings at its end). Assistant stage 1 in OffloadKit done (96 tests; Haiku both paths; unverified without a key). Held: kit stage 2 (trace log + eval set), notifications, memory. Nothing running in the cloud. Raw frames (design/reference/frames/) are git-ignored; old PNG frames remain in git history (clean before going public, with Eren).
MAC SESSION: reachable by SendMessage to `bridge:session_01GwfTHT8RGDLS5ArApizmPP` (name "Mac-side iOS build setup"); it messaged the lead 11-29: slice builds clean (Xcode 27.2, iOS 27.2 simulator), no source changes; Eren is shutting the Mac down, so it is OFFLINE until he reopens it; no phone install for now; he wants the full integration of the prototype done by the lead (parity system §48). Open: speech-recognition authorization shows iOS's generic "sent to Apple" text (UNVERIFIED 3): decide whether SpeechAnalyzer needs that authorization at all.
NOW (after messages 37–40; DL §46–§48): the iOS slice BUILDS AND RUNS on Eren's Mac (local Claude Code session, Opus; not visible via ListAgents; instructions go through Eren; it writes ios/BUILD_LOG.md) but looks unrelated to the design. Running: core pass 10 (LAST skeleton motion pass; iskelet maker a3be4f89ea2608ab7 → reports/core_pass10a.md); assistant design (thinker aa4e1948cd6e23a8a → docs/research/assistant.md; direction decided §47); native parity system (opus a70efe88fb746e849 → design/tokens.json, design/generate.py, design/reference/, docs/design_spec.md, docs/native_parity.md). NEXT: (1) publish pass 10, re-run design/capture.js; (2) native foundations builder in ios/Offload from tokens (Generated/Tokens.swift, Metal light shader, marks/leaf Shapes, Gallery screen, capture script) → Mac session builds, captures, diff; (3) home surfaces in the order of §46 with the parity loop; (4) build the assistant per assistant.md in OffloadKit. Eren delegated direction ("sen yönü bul"); taste still shown as samples; no calendar plans.
QUEUED (message 33), start when the iOS slice agent (af404018d9d67d0e2) returns, same agent or a new one, ONE writer on ios/OffloadCore: CORE HARDENING: mixed TR/EN input ("deadline cuma", "next Tuesday", "meeting 5 pm", English day/month names, am/pm) in the date resolver; fuzz/property tests for decoder and reducer (random op sequences keep invariants: no dangling ids, shares sum, undo round-trip, never crash); idempotent replays of the offline queue; schema versioning. Estimate told to Eren: slice on his phone 1–2 days after his local session opens; the full app matching the skeleton about 2–3 weeks of working days, depending on review rounds.
PASS 10 BRIEF MUST INCLUDE (message 32): all motion seamless (work, lines, days, grow/shrink, pops); day bar under Teslimler becomes its own adaptive slider (drag it; window + bar scroll when deadlines go beyond the visible days) and check its corner radii; EYES: moods think (.6), sleep (.5), offline (.4), wait (.95) in core.js MOODS hold the eye part-closed → no held part-closed eye outside real sleep; make sure moods return to idle (no stuck think); a visible build stamp in the shell tool strip (version + time) so he knows which build he sees; header: he still finds the text starting too high at 29% → lower default again and keep stepper; grain switch. He will open a LOCAL Claude session on his Mac for the Xcode build; find it with ListAgents and direct it with SendMessage.
NOW (after message 31): docs/PLAN.md is the plan (rewritten). Running: QA3 pops (sonnet a0102aad85b758bc9 → sketches/iskelet/QA3_pops.md), QA3 bot+stage (sonnet a41e9397308ed37e0 → QA3_bot_stage.md), iOS slice (opus af404018d9d67d0e2 → ios/OffloadKit + ios/Offload + ios/README.md; cannot compile iOS here). When QA3 returns: core pass 10 with the iskelet maker (root causes, general solutions, eyes never left closed, 'gren' switch off by default), then design_spec.md freeze. His Mac folder 'pofu' on Erens-MacBook-Pro is listed but not usable from cloud (Remote Control); he builds in Xcode himself. Told him honestly: first build may need fixes; he sends the first error text.
NOW (latest): İskelet v12 published (pass 9). Bot PARKED (DL §43; no bot work). Running: pure-Swift core (opus a0d28d64da7a26722 → ios/OffloadCore). After his look at v12: one QA sweep on a frozen snapshot + one fix pass. Hub (sketches/review) is stale since v2: update when a batch settles. Waiting on Eren: day-bar window ok?; header sentences; Claude key location; main branch; ten voice recordings (Mac/iPhone steps).
NOW (after message 28, DL §42): running: core pass 9 (iskelet maker a3be4f89ea2608ab7: pop from open work, radius audit, Sıra day bar back, header lower, leftovers → reports/core_pass9.md); bot activity sample (maker ac753f552c9e0f40f → sketches/bot_activity/); pure-Swift core (opus a0d28d64da7a26722 → ios/OffloadCore; Swift 6.0.3 at /opt/swift/usr/bin, installed in this container only; session moved to new personal environment 'offload' which allows download.swift.org; a fresh container needs the toolchain again). Dictation: never the keyboard; own stage; test Apple API vs Whisper-class. Waiting on Eren: header sentences; 3 tech decisions; main branch.
NOW (latest): İskelet v11 published (pass 8: pop A everywhere except overview/past pops; no ✕; filled waiting marks; compact work 59 px; stack plates move (CSS transition, not spring); no eye squint; week strip removed). Week sample published https://claude.ai/artifact/GPjb7eK1sN9sheqF2WGNHv (question sent; lead and maker lean 'without'). Tech evaluation done docs/research/tech_ai_dictation.md (3 decisions sent; offered to start pure-Swift core, awaiting yes). Nothing running. Next per rule: wait for his review of v11, then ONE QA sweep on a frozen snapshot + one fix pass (include: overview/past pops to form A, stack plates on springs, rapid-reversal minor). Waiting on Eren: header sentences; week sample; flicker on phone; start Swift core?; 3 tech decisions; main branch.
NOW (after message 27): İskelet v10 published; hub v2 published. Pops: A chosen (DL §41). Running: core pass 8 (iskelet maker a3be4f89ea2608ab7: pop A + message-27 addendum: no ✕, reverse close, filled waiting marks, compact work, stack motion, no eye squint, week strip removed → reports/core_pass8.md); tech evaluation AI+dictation (opus a336487daa682ab41 → docs/research/tech_ai_dictation.md); week sample (maker ae57fa2f1d3dcfe3e → sketches/week/). Waiting on Eren: header sentences; flicker on phone. After pass 8: one QA sweep on a frozen snapshot, one fix pass (work_system 'When to run a skeleton pass').
NOW (latest): İskelet v9 published (6b: flicker fixed, D22 corrections). Pop study published https://claude.ai/artifact/QQwQ2TjzcdXLkKfRdrsmmB (question A or B sent). Header voice proposal docs/research/header_voice.md (question sent). QA2 done (sketches/iskelet/QA2.md). Running: pass 7 (same iskelet maker: QA2 fixes + technical audit → reports/core_pass7.md). Waiting on Eren: week-ahead row ok?; pops A/B; header sentences; flicker on his phone. Then: bring chosen pop + header voice into skeleton; one bot activity sample (coffee) for him; update hub (maker a727fae691b91aea4, SKELETON_THUMB, add pops, drop highlight question); technical state report to him. New briefs must cite docs/quality_gate.md and docs/exemplars.md.
NOW (after dictation 22 + messages 23, 24; DL §40; docs/quality_gate.md; work_system 'Assessment 11-29'): running: pass 6b redirected (iskelet maker a3be4f89ea2608ab7: flicker root cause first, header ~23% with stepper, small work, mark box bug, sentence day line with flying pieces, flat clay, bot stays plain), pop study (maker ae8d34265930b3f5b → sketches/pops/), header voice (thinker a731d77fdd1fe2f7a → docs/research/header_voice.md), QA2 (sonnet a9b29c686e593af0e). Open question to Eren: which 'week ahead look' he wants back. Owed: technical audit report (code/files) after 6b; re-present open questions as easy items; update hub.
NOW (12:05 UTC): İskelet v8 published (pass 6a). Running: pass 6b (bot into the rig; iskelet maker a3be4f89ea2608ab7 → reports/core_pass6b.md) and QA2 (sonnet a9b29c686e593af0e on .qa2/snapshot.html → sketches/iskelet/QA2.md). Then: publish 6b; pass 7 = QA2 fixes (same maker); swap hub SKELETON_THUMB and republish hub; final short report to Eren with token total (docs/runs.csv).
HUB (the single link for Eren): https://claude.ai/artifact/SoBG7eKEqnQTG9Muo5VX8g — source sketches/review/index.html (SKELETON_THUMB constant to swap after pass 6/7; hub maker a727fae691b91aea4 can be resumed). PLAN 8a+8 done.
PROGRESS (11-29 11:10 UTC): PLAN step 1 done (core pass 5 verified, İskelet
v7 published). Running: core pass 6 part A (iskelet maker a3be4f89ea2608ab7:
day line morph, highlight switch, raise header, no chevrons →
reports/core_pass6a.md), bot study (a2b03f2d6ea8fc5b3), bookkeeping
(sonnet afefb0ed0f7a4d5dd, PLAN step 7). DONE since: bot study published https://claude.ai/artifact/YV6uA96xaXCfQQsSvtq436; bookkeeping (PLAN step 7; GAPS now 123: 50 built/29 study/44 not started). Running also: presentation system + hub maker a727fae691b91aea4 (PLAN 8a+8). Next: bot study publish(done) → pass 6
part B (bot into skeleton) → 8a presentation system → QA2 → pass 7 → hub.

`docs/PLAN.md` is the plan for the next hours (dictation 20): follow it
step by step without asking Eren. Then `docs/eren/POOL.md`, `EYE.md`,
`docs/work_system.md` ("Review load", "Budget review").

## Who and how
Eren (designer, Turkish; talk to him in Turkish, plainly, one question at a
time; docs and code in English). He is asleep; work continues overnight
inside the plan below. Long unbroken messages from him are dictated; archive
every one verbatim in `docs/eren/` and trace its items before planning.

## Where things are (all published artifacts are private to Eren)
- Whiteboard of coded screenshots (main review surface):
  https://claude.ai/artifact/GBRedk6DVNwKo3puD55MYA — source `sketches/whiteboard/`
  (`python3 build.py`; rows G, D, K, Y, A; `pick` = lead's note, `eren` = his verdict).
- İskelet, the merged structure prototype (base theme "Düz"):
  https://claude.ai/artifact/Hc1JUGeA1jcatubMCWCfQb — source `sketches/iskelet/`
  (`SPEC.md`, `THEME_API.md`, `THEMES.md`, `core.js`, `themes/`).
- First-look visual directions (Keçe, Su, Mürekkep, Kil; round 1, interrupted):
  https://claude.ai/artifact/UXd545jiUSbryf3EbPzNks — `sketches/directions/`.
- Workbench with live prototypes and the spread-work board:
  https://claude.ai/artifact/MYnLGYDsUZRsbn7yQVTeqm — `sketches/workbench/`
  (publish with `url` set to this link; capabilities db+user).
- Sketch 01 (old): https://claude.ai/artifact/9PeysaXFinZd14yo1uYtm6.

## Now: round 5 (dictation 14, 2026-11-29)
Done and published: core pass 4 (İskelet v6), form study
(https://claude.ai/artifact/2YzMQBKFfVQ3eYCtNqanWs), material study
(https://claude.ai/artifact/BkWRCpj6swvb24h6v3F3wm). Budget rules:
work_system.md "Budget review 11-29".
Object studies are DONE and published: groups + work with shares
(https://claude.ai/artifact/C8zP5Z233JLo9CiuxJQZnU; lead's pick G3+G4, W3
with W8's line) and deadlines
(https://claude.ai/artifact/Wp2cq3Lv8UvHMCZvBzosEv; maker's picks Oluk,
Takvim, Mercek). No agent is running.
READ `docs/eren/POOL.md` FIRST for what Eren wants now (22 topics,
merged through dictation 16; its last section lists ten questions and
the stale ledger rows). Dictation 16 is archived (ledger D16, DL §35).
Dictation 18 archived (ledger D18, DL §37, §38). REVIEW-LOAD RULE is in
force (work_system.md "Review load"): at most three options per part,
one question per page, at most two pages waiting; decide by EYE/POOL
where possible; decided parts go into the skeleton.
Running: core pass 5 (maker a3be4f89ea2608ab7): the one skin "Kil" with
Erik ve kayısı, Rafine marks, leaf, sea-floor light on surface 6, groups
by rule 1+4 with morphs, work = share in front opening to week graph,
deadlines = Sıra strip + blurred overview; report
reports/core_pass5.md, sheet .shots/core_pass5.jpg. When it returns:
verify build + shoot, publish İskelet (same path), add to JOURNEY.md,
tell Eren ONE thing to look at.
Waiting for Eren: material round 3
(https://claude.ai/artifact/3KJeHccENPnU17tNYtqtK1), one question
(highlight A/B/E). Light round 2 is published too
(https://claude.ai/artifact/MuGE76JRwYw5MNiVSmrVdD; no question).
Dictation 19 (ledger D19, DL §39): NOTHING is hidden from Eren; tiers
instead; he reviews in batches from ONE hub page: build
`sketches/review/index.html` (links, what to look at, the question)
when core pass 5 and the bot study are in, and publish it. Also running:
bot study (`sketches/bot/`, maker a2b03f2d6ea8fc5b3) and a Sonnet pool
rebuild + `docs/eren/GAPS.md` (a77889dec0a51e7c6). POOL.md is current through dictation 16: rebuild with Sonnet
once core pass 5 is in (dictations 17 and 18 are in ledger only).
The artifact webhook limit (10) is reached; new artifacts are not watched.
Waiting for Eren: his picks on the material study (question: star marks
vs pebbles); the `main` branch; OPEN 12-17 explained one at a time (he
has not understood them yet; explain with a picture).
Next after his picks: the core maker (a3be4f89ea2608ab7) builds the one
skin from the picks; track D bot customization and body animations.

## Earlier: round 3
, the shared system (Eren, message 12)
Pack: `sketches/iskelet/ROUND3.md`. Themes are FROZEN (all four built,
switch live, zero errors; sheets were made with `node sheet.js`; reports
in `sketches/iskelet/reports/themes_round2.md`). Not yet published.
Core passes 1, 2 and 3 are DONE, published (İskelet version 5) and
committed: fixes + motion runtime, bot rig + sound + haptics, background
engine + mood posture (`reports/core_pass{1,2,3}.md`). No agent is running.
Maker a3be4f89ea2608ab7 holds the context if more core work is needed.
Known weak spots: Q3 background and real fps unmeasured (software GL);
speak vs rest close at 33 px; wall texture faint at Q2; QA minors 18, 19,
27, 32 open; rows still rebuilt with innerHTML.
Waiting for Eren: talk about the four themes; OPEN_FOR_EREN 1 and 12-17;
the provisional tour line. Morning report was given in chat on 11-29.
Next, in order, ONE maker at a time on shared files:
1. Core pass 1: QA.md + API gaps + Eren's stage-scroll note + test chips
   outside the phone + BLOCKING items of the critique.
2. Lead reads SYSTEMS.md, decides, then core pass 2 builds the systems
   (motion, sound, bot, background engine) into core and the base theme.
3. Build, publish İskelet (same file path → same link), add theme and
   base rows to the whiteboard, republish.
4. Morning report in Turkish: done / broke / work system v2 in five lines /
   what waits for him. First question: may I create `main` for pull requests.
Trigger trig_01NNnG7FBVT46Dpa6ZLGPrVr has fired; nothing scheduled now.

## Done tonight (already in the repo)
Spread-work model draft 2 (`docs/spread_work_model.md`, critiqued) ·
proposals for the past, the shape of the day and timed things
(`docs/research/`) · the ledger (273 items) and idea pool · the capture test
(Haiku: 21/24 pass, nothing lost; `docs/research/capture_test/`) ·
retrospective, round protocol, budget rules, agent roles
(`.claude/agents/`: maker, thinker, critic, auditor).

## Standing rules that are easy to forget
- At most four Opus runs at once. State the budget before a stretch.
- Quality first: a redo costs more than doing it right once.
- The lead may make a design piece itself when that is the best route.
- No reference is a starting point. Texture lives in the background, at a
  fine scale ("zoomed out"), quiet.
- Nothing Eren says may end without a trace.
