# State — handoff for the lead after a context compaction

Written 2026-11-28 late night. If you are the lead (Fable) and your context
was just compacted, read this file first, then `CLAUDE.md`,
`docs/work_system.md` (Round protocol, Budget rules), the tail of
`docs/decision_log.md` (§20–29), `docs/OPEN_FOR_EREN.md` and
`docs/eren/LEDGER.md` (first three sections).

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

## Now: round 3, the shared system (Eren, message 12)
Pack: `sketches/iskelet/ROUND3.md`. Themes are FROZEN (all four built,
switch live, zero errors; sheets were made with `node sheet.js`; reports
in `sketches/iskelet/reports/themes_round2.md`). Not yet published.
Running: ONE maker (a3be4f89ea2608ab7) on core pass 1 (fixes + motion runtime), report → reports/core_pass1.md; resume the SAME maker for SYSTEMS.md steps 2 (bot rig + sound) and 3 (background engine). Critique and SYSTEMS are done; decisions at the end of ROUND3.md. İskelet with four frozen themes is published. Older lines below are history:
- critic (aaf602e7961c3932a) → `reports/critique_core.md` (track A)
- thinker (a2d72e679da993f54) → `SYSTEMS.md` (track B)
- Sonnet QA (a28bc505d568ad1a9) → `QA.md`
- Kil maker (ab5fed023e62ebd50) told to wrap up its revision.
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
