# Work system

How Offload gets built. This file is kept short on purpose and changes only
when a measured signal says it should.

## Stages

1. **Sketch (browser).** Fast, divergent studies of interaction logic, layout,
   material and bot form. One self-contained HTML file each, opened on the
   phone through a link. Purpose: narrow direction in minutes, not hours.
   Sketches cannot carry haptics or true device feel and are never judged
   for those.
2. **Prototype 0 (SwiftUI, on device).** The surviving directions, rebuilt as
   SwiftUI with fake data, haptics and sound. Feel is judged only here.
3. **V0 stage show**, then spec, ADRs and the V1 build.

## Roles

Smallest team that works. A role is added only when a recurring job exists.

| Role | Model | Job |
|---|---|---|
| Lead | Fable | Direction, interaction model, synthesis, briefing, final review |
| Maker | Opus | Research notes, sketches and prototypes from a written brief |
| Checker | Sonnet | Screenshot audits, routine fixes, tests |
| Runner | Haiku | Capturing frames, extracting data, scanning files |

Every agent brief states: the feeling the work serves, the question it
answers, what is already ruled out, and how the result will be checked.

## Orchestration (from sketch round 4)

The lead no longer writes prototype code. The lead writes the product logic
(`docs/product_logic.md`), decides which question each prototype answers and
which variants it compares, briefs the makers, and reviews their frames.

- One Opus maker owns the shared foundation: the workbench shell and kit
  (`sketches/workbench/`, contract in `CONTRACT.md`).
- One Opus maker per prototype, in parallel, each writing only
  `protos/<id>.js` against the contract.
- Makers look at their own rendered frames before reporting. The lead looks
  again before publishing.
- Everything Eren sees is one artifact, updated in place. Old versions live
  in its "Sürümler" log. A new artifact is opened only at a big jump.
- Eren answers questions inside the artifact; the lead reads them from the
  artifact's data store at the start of the next round.

## Orchestration playbook (from 2026-11-28 night)

**The lead (Fable) does:** understand Eren; decide what question each piece
of work answers; write the shared systems first (structure spec, contracts,
models) so makers never re-solve the same problem; brief; review frames;
merge; report. The lead does not write prototype code.

**Roles** (definitions in `.claude/agents/`):

| Role | Model | For | Typical cost |
|---|---|---|---|
| thinker | Opus | one open logic question → one merged answer, text only | low |
| critic | Opus | attack a model or build before Eren sees it, text only | low |
| maker | Opus | one prototype, theme or board from a brief | high |
| auditor | Sonnet | the ledger: is anything Eren said lost | low |
| runner | Sonnet | captures, board updates, mechanical edits | low |

**The loop for a hard question** (Eren's "widen, trim, widen, trim"):
independent proposals or one thinker → the lead merges → a critic attacks →
the lead revises → only then a maker builds it. Text is cheap; code is not.

**Briefs always carry:** the feeling served; the one question answered;
what is already decided and what is rejected; the files the maker may
touch; the shared system it works inside; how the result is checked; what
to report. Eren's own words (`docs/eren/`) are named as the judge.

**Budget.** Eren is wary of many agents. Per working stretch the lead
states a ceiling and what each run is for, prefers resuming an agent that
already holds the context over starting a new one, prefers text loops over
builds, and never starts a run outside the stated plan. High-cost runs
(makers) are counted separately from low-cost ones.

**Nothing is lost.** Every long message from Eren is archived verbatim in
`docs/eren/`. The auditor keeps `docs/eren/LEDGER.md`: each statement
itemized with its status and where it went. The lead reads the ledger's
LOST and Open rows before starting a round.

**Review surface.** One whiteboard of coded screenshots is the main place
Eren looks; live prototypes are for trying by hand. Test controls never sit
inside the component being judged.

## Checking

- Sketches: rendered in headless Chromium at iPhone size; the lead looks at
  the frames before Eren does.
- SwiftUI: to be defined when the iOS pipeline exists (macOS CI screenshots).

## Signals

| Stage | Rework loops | Rough cost by role | Issues Eren found that review missed |
|---|---|---|---|
| Setup + research | – | – | – |

## Lessons

(none yet)
