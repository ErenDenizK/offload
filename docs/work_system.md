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
