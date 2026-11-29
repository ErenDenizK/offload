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

## Now: round 4 (dictation 13, 2026-11-29 morning)
Pack: `sketches/iskelet/ROUND4.md`. Eren is at breakfast and expects, on
return: examples, the fixed skeleton, specific questions, next steps.
Running: A core pass 4 (maker a3be4f89ea2608ab7, reports/core_pass4.md);
B form study (sketches/forms/); C material study (sketches/material/).
When each returns: review its sheet, publish as an artifact with a
Turkish notes view and ONE question, commit. Then tell Eren in Turkish.
Still owed to him: plain explanations of the tour line and OPEN 12-17,
one at a time; the `main` branch question. Track D (bot) not started.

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
