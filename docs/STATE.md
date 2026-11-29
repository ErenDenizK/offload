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
Dictation 17 archived (ledger D17, DL §36): light chosen and tuned,
marks settled. Published, waiting for his review: deadlines round 2
(https://claude.ai/artifact/98BgSM4C5VCQKyKUH14gc7), group + work round 2
(https://claude.ai/artifact/2GEybTWmgVF49bVZc2BBc6).
Running: material round 3 (`sketches/material3/`, maker
a10aac2fe6e6484ba: highlight, day line morph, pile) and light round 2
(`sketches/light2/`, maker a7bba3d499f95822a: tuned light + texture and
material colour). POOL.md is current through dictation 16 only; rebuild
it after the next dictation. The artifact webhook limit (10) is reached.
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
