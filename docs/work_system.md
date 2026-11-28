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
