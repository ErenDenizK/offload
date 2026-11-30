# State — handoff for the lead after a context compaction

## READ THIS FIRST (rewritten 2026-11-30, after Eren's second live test and dictations 49 to 53)

Eren tests on his phone and gives feedback in dictations. Short, glanceable
Turkish; do not ask him simple questions (work_system: "Do not ask Eren what
the sessions can decide"). Decisions that are his wait in OPEN_FOR_EREN.md.

### The one goal now
FUNCTION first, then MOTION, on the native app, to match the frozen browser
prototype (DL §48) and his live feedback (LEDGER D49, D51, D53). Character,
worlds and onboarding are thinking and cheap sketches only (D52, D53); no
native work on them yet. Token discipline stays (work_system).

### Who does what
- THIS cloud session = lead. Owns docs/, design/, sketches/ (frozen skeleton
  stays frozen; sketches/worlds is a maker's work in progress), ios/OffloadCore,
  ios/OffloadKit. Swift 6.0.3 at /opt/swift/usr/bin (may vanish if the
  container is replaced: reinstall from download.swift.org).
- MAC session = native builder (Opus). Owns ios/Offload/ (not Generated/),
  ios/scripts/, ios/reports/, ios/BUILD_LOG.md. Reach it ONLY with
  mcp__claude-code-remote__send_message, session_id
  session_01GwfTHT8RGDLS5ArApizmPP. Brief: ios/PORT_BRIEF.md. It must not
  drive his phone while he tests (D49 #6). Install: ios/scripts/install_phone.sh.
- Rules between the two: work_system "Two sessions, one branch"
  (git pull --no-rebase before push; never force/rebase/reset; conflict =
  stop and message). Branch: claude/affectionate-pasteur-sbr1kx only.
  Commit trailer: both Co-Authored-By lines + Claude-Session line. Before
  pushing generated or kit code run `python3 design/test_design.py` and
  `swift build`.

### Where the port stands
- Skeleton FROZEN at v13 (design/reference/prototype_v13.html).
- Parity system done (tokens.json -> generate.py -> Generated/Tokens.swift;
  goldens, motion JSON, fixtures, compare.py; docs/design_spec.md,
  docs/native_parity.md, docs/port_dossier.md). Reports: ios/reports/.
- Native: home, Metal light and surface, pops from every source with menus
  and sentence parts, work and group open/close (one morphing work backing),
  deadline overview, past days, day line, stage with placing tour, haptics,
  sounds, Reduce Motion and adaptive light quality, bot rig with gestures.
  Table: ios/reports/motion_coverage.md.
- Installed on Eren's iPhone 17 by cable (Debug, Personal Team, 7-day
  profile, com.erendenizk.offload; rebuild to renew). The gear is gone: long
  press on the bot opens Settings (API key, Tanılama, debug sample days).
- Live on his phone: Turkish dictation works (DictationTranscriber fallback);
  the AI path answers; dictation ends after 1.8 s of silence (built, not
  reported on by him yet); the placing tour is built and checked on the
  simulator (he saw the first version missing in D49).
- Assistant opened up (DL §51): up to four short sentences, talk routes to
  it, Haiku 5.5, big first and cheaper later. Notifications and durable
  memory are NOT built.

### Open technical problems
1. SOLVED: AI slowness. Every call ended at ~26 s because of the
   structured-output schema (likely grammar compilation, per commit 33ee4cd).
   The schema now travels in the prompt and the core decoder checks it.
   Calls on his phone then took 0.7 to 1.4 s (BUILD_LOG, second live test).
2. UNVERIFIED LIVE (built or tested only offline; ask him to try, do not
   claim they work):
   - the repair turn: a turned-down fast answer goes back to the model once
     with what was wrong (aa99389);
   - the "... lazım" prompt rule (fast prompt fast-2026-11-30.1 and .2);
   - the assistant's longer replies (needs a canned assistant to see the
     four-sentence layout; BUILD_LOG);
   - the cause of his "anlamadım": requests were HTTP 200, so it is a
     refusal after parsing; read evidence.json (route, refusal codes) from
     his phone. Not yet read.
3. Motion list from D51 and D53 (BUILD_LOG "Open"): share-row corner morph,
   group close as the reverse of open, fixed entries, carrying a thing,
   message box positions, list re-lay jump after a pop outcome, "Staj maili"
   pop, strip-card pops, "Geri al" line behaviour, bot speed.
4. Real-device numbers: 120 Hz (key added, not yet measured; the phone
   auto-locks), GPU time, energy, launch time.

### Decisions that must not drift (see decision_log §40 to §51, EYE.md,
exemplars.md, quality_gate.md)
- Feeling first: relief; no guilt, praise, red, streaks, exclamation marks.
  Few things, each finished.
- Bot: the plain ball, not human; one well-made character, not selectable
  (research only, docs/research/character_worlds.md).
- Pops: design A; no close mark; tap outside closes; grows from the touched
  thing. Surface: flat clay. Week: the Sıra day bar.
- Assistant (§47, §49, §51): conversational, Haiku 5.5 on both paths,
  proposals applied only after yes, no voice replies; tone limits unchanged.
- Dictation never through the iPhone keyboard (§42).
- The API key is never in the repo, logs or messages (§50); he enters it in
  Settings (Keychain).
- Everything bound to one system, nothing hard-coded (his rule, repeated in
  D51 #15): menus come from core ops by state; state -> style.
- Worlds stay within clay and dark (D53 #1; research §2).

### Waiting for Eren (do not ask; mention only when relevant)
His list of animation errors (T50 #2); the character, worlds and onboarding
questions (character_worlds.md §5); header sentences
(docs/research/header_voice.md); where Settings is entered (now long press
only); bot taste round; main branch; Apple Developer Program (he will buy);
OPEN_FOR_EREN.md items.

### Records
Every message of his is archived and traced: docs/eren/ (verbatim files,
LEDGER.md through D53), docs/decision_log.md through §51, docs/JOURNEY.md
through #32, runs in docs/runs.csv, ios/BUILD_LOG.md and ios/reports/ for the
native side. POOL.md is through dictation 21 (rebuild when the port settles).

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
