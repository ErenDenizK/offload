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

## Retrospective — day 1 (2026-11-28)

**What worked**
- Reading back the understanding before doing anything.
- Fast browser sketches, then Eren's eye. Each round moved the design.
- The whiteboard of coded screenshots: he could see everything and dictate.
- Text loops (independent proposals → merge → critic). Cheap and sharp;
  the critic found real holes before any code existed.
- Verbatim archive plus the ledger: six lost statements were recovered.
- First-look visual directions built in parallel against one brief.

**What went wrong, and the rule that follows**
1. *A borrowed look* (the first sketch wore a reference's costume).
   → References are single hints; a maker's brief names the feelings, never
   an app to resemble.
2. *Tool before content* (the workbench was large and heavy; a round of
   fixes was built for a surface Eren had already left).
   → Ask first: does he need to look, or to try? Looking is the default and
   it means the board. Never polish a surface before he has confirmed it.
3. *Details lost between his words and my summaries.*
   → Archive, then ledger, before planning (see the round protocol).
4. *Makers re-solving structure* (directions ran before a shared skeleton).
   → The shared system is written and built first; themes dress it.
5. *Too many full prototypes at once.*
   → Components on a board for logic questions; one merged full prototype
   for feel.
6. *A stray stop killed five makers;* their work survived by luck.
   → Makers write working files early and improve in place ("working
   first, polish after"). After any interruption: list agents, check files,
   resume what is still wanted.
7. *The technical track was silently parked* (speech-to-text waited for
   recordings; the AI design was forgotten).
   → A small technical step runs in every stretch, on cheap models.
8. *Questions piled up* against "one question at a time".
   → One question in chat; everything else waits in
   `docs/OPEN_FOR_EREN.md`, shortest first.
9. *Test controls inside the component* were read as design.
   → Test controls sit outside, visibly different.
10. *Noisy commit history* from the commit-on-stop hook during agent runs.
   → Accept frequent commits on the working branch; mark big steps with a
   pull request for Eren to review. No version numbers.

## Round protocol

1. **Archive** Eren's message verbatim (`docs/eren/`). Long unbroken text is
   dictation (expect mis-heard words); text with paragraphs is typed.
2. **Ledger delta:** itemize it; every item gets a home (decision log, spec,
   idea pool, open list) before any work starts.
3. **Plan with a budget line:** what runs, on which model, why, and the
   ceiling. Say it to Eren.
4. **Text loop** for anything unclear (thinker → lead merge → critic).
5. **Build** inside the shared system (one maker per independent piece).
6. **Lead review** of real frames before Eren sees anything.
7. **Board** updated; live link only where trying by hand matters.
8. **Recap:** what was done, what broke, what waits for him (one question
   in chat, the rest in `docs/OPEN_FOR_EREN.md`).

## Who does what

- **The lead itself:** understanding Eren, shared systems, merging, review,
  and any piece where taste is the whole point and a brief would lose it
  (a key visual, the bot's character, a single beautiful element).
- **A Fable subagent:** rare; one hard, open-ended problem that needs the
  same level of judgment but would flood the lead's context.
- **Opus (maker, thinker, critic):** goal-driven briefs. Give the goal, the
  feeling, what is decided, the boundaries and how it is checked; do not
  dictate the path.
- **Sonnet / Haiku (auditor, runner, tests):** precise task definitions:
  exact inputs, exact outputs, steps, and what not to touch.
- Do not split one job into "one model plans, another executes" unless the
  plan is itself a deliverable; hand-offs lose detail.
- Quality first: a redo costs more than doing it right once.

## Budget rules

- At most **4 Opus runs at the same time** (5 is the hard limit, not used
  without a reason stated to Eren). Sonnet and Haiku runs are cheap but
  still listed.
- Prefer resuming an agent that holds the context over starting a new one.
- Prefer a text loop over a build; prefer one merged build over several.
- Every stretch starts with a stated ceiling; work outside the stated plan
  does not start without Eren.
- A self-scheduled check exists only while unattended work is running.

## Checking

- Sketches: rendered in headless Chromium at iPhone size; the lead looks at
  the frames before Eren does.
- SwiftUI: to be defined when the iOS pipeline exists (macOS CI screenshots).

## Signals (measured, day 1)

Tokens and wall time per run, from the run notifications.

| Kind of run | Model | Tokens | Time | Outcome |
|---|---|---|---|---|
| Research note | Opus | 140–205k | 2–5 min | 3 notes; vendor facts largely unverified (network) |
| Workbench shell + kit | Opus | 292k | 32 min | Worked; surface later abandoned by Eren |
| Prototype (grouping / touch / talk) | Opus | 250–295k each | 27–32 min | 9 variants; none won whole; parts kept |
| Component board (spread work) | Opus | 246k | 28 min | 5 directions; fed the merged model |
| Whiteboard | Opus | 209k | 19 min | The surface Eren actually used |
| Whiteboard row | Sonnet | 114k | 6 min | Clean |
| Directions page | Sonnet | 96k | 3 min | Clean |
| Visual direction, round 1 | Opus | interrupted at ~15 min | — | All four usable anyway |
| Skeleton | Opus | 435k | 53 min | The merged structure; reusable by themes |
| Thinker (past, day shape) | Opus | 110–137k | 2 min | One merged answer each |
| Proposal (spread work ×3) | Opus | 104–115k | 1.5 min | Converged; one merged model |
| Critic | Opus | 109k | 2 min | 7 real holes found before any code |
| Auditor (ledger) | Sonnet | 200k | 6 min | 273 items; 6 lost statements recovered |
| Capture test (set / run / score) | Sonnet / Haiku / Sonnet | 99k / 90k / 89k | 2 / 1 / 1 min | Haiku 21/24, nothing lost |

What the numbers say:
- A build costs 250–435k tokens and half an hour; a text run costs about
  110k and two minutes. Three text runs before a build are cheaper than one
  wrong build.
- The most valuable runs were the ones that produced something reused
  (skeleton, whiteboard, ledger, model). The least valuable polished a
  surface before Eren had confirmed it.
- Rework so far: the presentation surface (twice), the visual costume
  (once), the workbench fix round (abandoned). All three came from building
  before asking what he needed to see.
- Issues Eren found that the lead's review missed: tap meaning two things;
  deadline placed on its due day; borrowed look; tool too heavy; test
  controls read as design; dictation highlight broken per word.

## Lessons

(none yet)
