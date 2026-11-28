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

## Running right now (four Opus makers, the agreed maximum)
Themes for İskelet, each writing `sketches/iskelet/themes/<id>.js`:
- minimal — agent acb62f81d956a3d2e
- sicak — agent a927ace3638060312
- sakin — agent a12fc17ff48240657
- kil — agent ab5fed023e62ebd50
They were told (by message) Eren's texture-scale note. When each reports:
look at its frames, do not start anything else expensive.

Also running: a Sonnet QA sweep of the skeleton (agent a28bc505d568ad1a9) writing
`sketches/iskelet/QA.md`. When it reports and the four themes are in, give
QA.md to ONE maker for a single fix pass on `core.js`/`core.css` (themes
must keep working), then rebuild and republish.

A self-scheduled check fires at 2026-11-28T23:43Z (trigger
trig_01NNnG7FBVT46Dpa6ZLGPrVr). Delete it once the night's work is done.

## The rest of tonight's plan (do not go beyond it)
1. When all four themes are in: `cd sketches/iskelet && python3 build.py`,
   look at frames of each theme yourself (home light/packed, pop + menu,
   stage), publish `dist/index.html` to the İskelet link (same file path).
2. Add theme frames to the whiteboard as new rows (one cheap Sonnet runner,
   or by hand with the existing capture script) and republish it.
3. Write the morning report for Eren in Turkish, in chat: what was done,
   what broke, what waits for him (lead with the first row of
   `docs/OPEN_FOR_EREN.md`; mention the rest exist).
4. Commit and push after every step (branch
   `claude/affectionate-pasteur-sbr1kx`; commit trailer credits both, see
   `CLAUDE.md`). No pull request yet: there is no `main` to target; asking
   Eren to allow creating it is open question 1.

## Owed to Eren: the work system, designed by the lead itself
He asked several times and was not answered properly: design the
orchestration from your own knowledge and judgment (not by restating his
remarks), make agents stronger rather than more restricted, and report back.
`docs/work_system.md` now has measured signals for day 1. Still to do, by
the lead, as real design work (not a list of his rules): how context is
packed for each kind of run; what a brief template looks like per model;
when an unattended critic→revise loop runs and when it stops; how the lead
keeps its own context small (contact sheets and written visual reports from
runners instead of reading every frame); what is automated by scripts
(capture, board, ledger delta, state file); how cost is tracked per stretch.
Write it as "Work system v2" and tell him what changed and why, in Turkish.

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
