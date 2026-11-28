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

## Running right now (updated after dictations 10–11)
- Themes minimal (acb62f81d956a3d2e) and sakin (a12fc17ff48240657): still building.
- Kil (ab5fed023e62ebd50): finished, resumed once for a revision (no window
  background; stack rows readable). Sıcak: finished. Condensed reports and
  the merged API-gap list: `sketches/iskelet/reports/themes_round2.md`.
- Sonnet QA sweep (a28bc505d568ad1a9) → `sketches/iskelet/QA.md`.
- Self-check trigger trig_01NNnG7FBVT46Dpa6ZLGPrVr; delete when done.

## Tonight's plan (Eren, dictation 11: the effort now goes into the skeleton)
1. Themes: no more polishing after the running ones end. Build, make one
   contact sheet per theme (`node sheet.js`), publish İskelet, add theme
   rows to the whiteboard. They are material for tomorrow's talk.
2. Skeleton: ONE Opus maker, one pass on `core.js`/`core.css`/`shell.html`:
   QA.md + the API gaps + Eren's stage-scroll note + test chips outside the
   phone (all listed in `reports/themes_round2.md`). Themes must keep
   working. Then, style-independent, on the base theme only: build what is
   planned but missing (check `docs/spread_work_model.md`,
   `docs/research/day_shape/`, `docs/research/past/` against SPEC.md).
   One maker at a time; no parallel variants.
3. Morning report in Turkish: what was done, what broke, work system v2 in
   five lines (what changed, why), what waits for him. First question: may
   I create `main` so pull requests have a base.
4. Commit and push after every step.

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
