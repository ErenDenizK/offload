# How we work now (2026-12-01)

**This section is the rule. Everything below it is history: where it disagrees, this wins.** Written after Eren asked the lead to audit its own way of working (ledger T84).

> **This week (T135, 2026-12-14 to 2026-12-21):** the lead runs no sub-agents. What needs a second pair of hands goes to Codex CLI on the Mac. Look again on 2026-12-21 or at his word.

## What went wrong (the lead's audit of itself)

- **Too many fronts at once.** Nine review pages were open for Eren at one time (worlds, bot, relations, first run, settings, icon, scenarios …). He reviews one at a time; the rest aged and some were rebuilt before he had looked.
- **Rounds started before the last one was judged.** Three design rounds were launched on feedback he gave to an earlier version, and re-sent after he had stopped them once.
- **Agents resumed until they were huge.** A resumed agent pays for its whole past on every round: the bot study grew from about 250 k to about 660 k tokens over five rounds; worlds to about 445 k. Cloud sub-agents used roughly five million tokens in a day and a half.
- **Work queued behind other work without telling him.** His visual items sat for hours behind the AI migration; he believed they were lost.
- **The Mac session waited idle** for a compact for an hour because the lead told it to.
- **Too many tracking files** that overlap (STATE, POOL, VISUAL_ITEMS, handoff, NEXT, motion_coverage, EVALUATION) and went stale against each other.
- **Relaying every message.** The lead answered each Mac report with a full status; most of it he did not need.

## Rules

1. **Phone first.** Anything Eren reports from the phone goes before any design study. The Mac session is never told to wait for something that is not a hard dependency.
2. **At most two design studies are open for his verdict at any time.** A third starts only when he has ruled on one. The order is his last-stated priority, then what unblocks the build.
3. **No new round on a study until he has ruled on the last round of that study.** His silence is not a verdict.
4. **Fresh agents, not resumed ones.** Each study folder keeps `NOTES.md`: the rules, his verdicts with ledger ids, what was tried and dropped, where the build script is. A new round is a fresh agent that reads `NOTES.md`; an agent is resumed at most once, and never past about 300 k tokens.
5. **One brief, one deliverable, one page.** A round changes one thing he asked for; it does not also re-explore.
6. **Cheap by default.** Sonnet for audits, records, checks and mechanical edits; the strong model only for judgment code and design making. Records upkeep runs once at the end of a working day, not after each event.
7. **Batches to the Mac session, not drips.** One message with an ordered list; reports come back per install as "on the phone since <commit>" lines. The lead does not forward each report to Eren.
8. **The lead speaks to Eren when:** something reached his phone; something needs him (and only he can give it); he asked. Otherwise it works silently. Messages are short: a table of what changed, what is not there yet, what he must do.
9. **Agents work in their own git worktree and remove it when done.** Nobody stages without committing. Nothing that does not build is pushed.
10. **Design method:** skeleton form first (§59); nothing tilts or bends toward the viewer (§58); expectations before prompt rules (§55).
11. **Nothing he says is lost:** long messages archived verbatim in `docs/eren/`, itemised in `LEDGER.md`; every open item has exactly one home (below).
12. **Product steps over small tests (T85, §62):** budget goes to work that moves the product (a surface built, a flow planned). A verification run happens only when the next step depends on its answer.
13. **Built, seen, settled (2026-12-04 review).** Every item carries three states: built (code), seen (on his phone since a commit), settled (he tried it and has no open remark). "Installed" is never reported as "tested".
14. **A spoken "fine" is provisional** until he has used the thing. Build it reversible, behind a developer switch (the stage bot's growth was approved in words, built, and rejected on the phone).
15. **Restate before building.** A central concept or spatial instruction is restated in one line or a small drawing first; when he names an earlier artefact as the reference, open it (the world picker was built three times on a misreading).
16. **Change the medium, not the variant.** Three rounds without convergence, or one failed procedural round on natural imagery, means another tool: an asset, a photograph, a test on the phone. Prove with one still before motion.
17. **Every message between sessions is logged** in `docs/SESSION_MESSAGES.md`. What we learn about method goes to `docs/METHOD_NOTES.md` the same day and into `docs/playbook/` at a pause.
18. **The lead audits itself weekly**, not when Eren is already annoyed: what is open at once, tokens per agent (one line per run in `docs/runs.csv`, written when the run reports), stale files, items without a home.
19. **The lead reads what it distributes.** A file too large to read is not published; frames are sent instead. A round that regressed is not shown as a candidate.
20. **Secondary surfaces are listed with an order** in `docs/STATE.md` (first run, empty state, settings look, third world, icon, sounds), each with skeleton / look / built / settled, and counted against the definition of complete weekly.

## One source for each thing

| Question | The one file |
|---|---|
| What did Eren say, and where did each point go? | `docs/eren/LEDGER.md` (+ verbatim archives beside it) |
| What was decided? | `docs/decision_log.md` |
| What is open? | `docs/POOL.md` |
| What is designed and not built, and what does it need? | `docs/handoff/README.md` |
| What is on the phone, item by item? | `ios/reports/motion_coverage.md` → "Eren's open visual items" |
| What is the Mac session doing next? | `ios/NEXT.md` |
| Where does the whole project stand (for a session that starts cold)? | `docs/STATE.md`, top section |
| The story, for content | `docs/JOURNEY.md`, `docs/CONTENT_LOG.md` |
| What sessions told each other | `docs/SESSION_MESSAGES.md` |
| What we learned about method; the handbook shared with other projects | `docs/METHOD_NOTES.md`, `docs/playbook/` |

Files that are history only and must not be used as instructions: `docs/OPEN_FOR_EREN.md`, `docs/PLAN.md`, `ios/PORT_BRIEF.md`, `docs/VISUAL_ITEMS.md` (a pointer), `docs/eren/POOL.md` (a pointer), `docs/EVALUATION.md` (a snapshot of 2026-12-01), and every section of this file below this one.

---

# Work system

How Offload gets built. This file is kept short on purpose and changes only
when a measured signal says it should.

## Work system v2 (designed by the lead, 2026-11-28 night)

Day 1 showed where the system really leaks. It is not the makers' skill.
It leaks at four joints: (a) between Eren's words and a brief, (b) between
a maker's work and the lead's eyes, (c) between parallel makers who meet
the same gap, and (d) in the lead's own context, which filled up and had
to be compacted in the middle of a night's work. v2 is built around those
four joints. Everything below is a decision of the lead; change it only
when a measured signal says so.

### 1. The lead's context is the scarcest resource

A maker's context is thrown away after its run; the lead's has to last the
whole project. So nothing large flows *into* the lead that a file can hold.

- **Reports are two-layer.** An agent writes its full report to a file next
  to its work (`REPORT.md` or `reports/<id>.md`) and hands back at most
  ~150 words: verdict, what failed, what it needs from the lead, where the
  frames are. Day 1 hand-backs ran 700–900 words each; four at once is a
  tenth of a compaction.
- **One image per piece.** Every build ends by producing a *contact sheet*
  (one JPEG, the fixed set of key frames in a grid). The lead reviews the
  sheet, and opens single frames only where the sheet shows a doubt.
- **State is on disk, always.** `docs/STATE.md` is rewritten at every
  step (what runs, what is next, what is owed). A compaction or a stray
  stop then costs minutes, not the thread.
- **The lead reads Eren raw, everything else distilled.** His words are
  never summarized for the lead; agents' words always are.

### 2. Context packs: makers stop re-reading the project

Each maker spent 100k+ tokens re-deriving what is decided. For each round
the lead writes one **pack** (`<work folder>/PACK.md`, like `THEMES.md`
tonight): the feeling, the question, what is decided, what is rejected and
why, Eren's exact sentences that judge this work (quoted, with file
references), the files that may be touched, the check command, the report
format. A brief is then three lines: role, pack, your piece. The pack is
the single place a mid-round correction is written, so every maker and
every later critic sees the same truth.

### 3. Eren's eye, written down

The lead's reviews missed things Eren saw at once. `docs/eren/EYE.md`
collects his recurring judgments as concrete tests (things separate
clearly; no flag repeated on every thing; texture quiet and fine; no fake
glass; one meaning per gesture; test controls outside; …). It is grown
from the ledger after each of his reviews. Critics and the lead's own
review run against it. It is a checklist of *his* taste, not a style
guide: it says what he rejects, never what to draw.

### 4. Briefs by model (strengthen, do not restrict)

- **Opus maker:** goal, feeling, pack, boundaries, check. No path, no
  step list. Ask for its own decision on every open point and the reason.
  Ask for "the weakest part, honestly": that line was the most useful
  sentence in every report tonight.
- **Opus thinker / critic:** one question; the material; Eren's words. The
  critic never sees the maker's rationale, only the thing and `EYE.md`,
  so it judges what a tired user would see.
- **Sonnet (auditor, QA, runner):** exact inputs, exact outputs, steps,
  the file to write, what not to touch, and a worked example of one output
  row. Sonnet does well what is specified and guesses badly what is not.
- **Haiku:** one transformation, one schema, examples. Never judgment.
- **The lead itself** makes a piece when taste is the whole point and a
  brief would lose it, and always merges.

### 5. The unattended loop (how work improves while Eren sleeps)

    maker builds → contact sheet → critic (EYE.md + frames, no rationale)
      → blocking items? → the SAME maker is resumed with the list → sheet
      → lead looks

- At most **two** critic passes per piece. After the second, what remains
  goes into the report as known weaknesses; the loop does not chase
  perfection without Eren's eye.
- The critic sorts findings: *blocking* (breaks a rule in EYE.md or the
  spec, unreadable, broken) and *taste* (arguable). Only blocking items
  go back to the maker. Taste items wait for Eren; deciding them for him
  is how the borrowed look happened.
- Resume, never respawn: the maker that built it holds 250k tokens of
  context that a new one would pay for again.
- A critic costs ~110k tokens, a rebuild ~250k+. The loop is worth it
  only for pieces Eren will actually look at next.

### 6. Shared gaps are batched, never patched in parallel

Tonight two themes independently met the same holes in the theme API
(a stack has no colour, the background gets no scroll position, no voice
level, no per-theme notes). Rule: a maker never edits a shared file; it
works around the gap and lists it under "API gaps" in its report. After
the round the lead merges all gap lists and QA findings into **one** fix
pass by **one** maker on the shared files, then every piece is re-checked
by script. Shared checks live in the shared folder and take the piece as
a parameter (`shoot.js --theme <id>`), so makers do not fork the checker.

### 7. What scripts do, so no model has to

Build (`build.py`), capture and assertions (`shoot.js`), contact sheets
(`sheet.js`), the whiteboard (`whiteboard/build.py`), the run log below.
Anything done by hand twice becomes a script the third time. Scripts are
the memory that survives every compaction.

### 8. Cost is logged, per run

`docs/runs.csv`: date, role, model, piece, tokens, minutes, outcome, and
later whether the result was **kept by Eren**. Tokens per kept result is
the number the system is tuned on; day 1's lesson (text before builds,
ask before polishing) came from exactly that column. The budget line
stated at the start of a stretch is checked against this file at its end.
Ceiling unchanged: at most four Opus at once.

**Parallel variants (Eren, dictation 11):** several Opus doing the same
thing in different ways at once is not the default. Variants are explored
as cheap first-look frames or one after another, with his eye between.
General work happens style-independently on the skeleton; themes sit on
top of it and are material for conversation, not products to finish.

### 9. What changed against v1, in one glance

| Before | Now | Why |
|---|---|---|
| Long hand-backs into the lead | File report + 150-word verdict | The lead's context ran out |
| Lead reads many frames | One contact sheet per piece | Same |
| Makers read the whole project | One pack per round | 100k+ tokens saved per maker, one truth |
| Lead reviews by feel | `EYE.md` tests + critic | Eren caught what the lead missed |
| Critic used for models only | Critic → same maker, max two passes, blocking only | Quality without deciding taste for him |
| Makers work around gaps silently | "API gaps" list → one batched fix | Parallel makers met the same hole |
| Costs remembered | `runs.csv`, tokens per kept result | Tune on what Eren keeps |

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

## History: orchestration v0 (sketch round 4, superseded)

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

## Orchestration playbook v1 (still valid where v2 is silent)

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

## Budget review 11-29 (asked by Eren, dictation 14)

Spent so far, agents only: about 6 million tokens (see `docs/runs.csv`),
plus the lead's own context across several compactions.

Where it went and what it bought:
- Lost (about 1.1 M): the workbench surface (abandoned) and three early
  prototypes of which only parts were kept. Cause: building before the
  structure was agreed.
- Expensive for what it decided (about 1.2 M): four full skins. They did
  produce the decision "one version, from Kil", but a material study
  (0.25 M) would have produced most of it.
- Worth it: the skeleton and its four core passes (about 1.1 M; passes
  2 to 4 cost 65 to 85 k each because one maker kept its context), the
  form study (0.16 M for seven forms and a clear review), the ledger.

Rules from this:
1. Study before build. A question about form or material is answered by
   ONE agent making many variants on one sheet, greybox or on a fixed
   frame. Full builds only for what Eren has picked.
2. One long-lived maker per code base, resumed, never re-briefed from
   zero. Fresh agents only for independent studies.
3. Who does what: Opus drafts and builds. The lead (Fable) writes the
   brief, reviews by contact sheet, merges and decides; no separate
   "Fable pass" over finished work. Sonnet for QA sweeps and audits.
   Haiku for mechanical checks.
4. At most two agents at once by default; four only when the pieces are
   truly independent and Eren is waiting on all of them.
5. No critic or QA run on a study; only on things that will be kept.
6. Eren's dictations: archived verbatim (cheap enough), but the ledger
   items and where they went are the thing that matters.
7. Every run is logged with tokens; the lead reports the total at each
   big step.

## The pool and study pages (from dictation 16, 2026-11-29)

- `docs/eren/POOL.md` is the single current picture of what Eren wants,
  by topic, merged across all dictations: what stands, what a later word
  replaced, what conflicts, what is open. The ledger remains the trace
  per dictation; the archive remains the words. A Sonnet auditor
  rebuilds the pool after every two or three dictations or when the
  lead sees conflict. Briefs point makers at the pool's topic, not at
  five dictations.
- Study page format: no reliance on a Notes view. On each option's face,
  in a consistent coloured block: "Neye bak" (what to judge), "Mantık"
  (the logic), "Ne zaman" (which situation it is for), then plus/minus.
  The lead's question sits at the top of the page. Notes keep only
  research and leftovers.

## Review load (from dictation 18, 2026-11-29)

What the day's data says: 9 study pages reached Eren in about three
hours, roughly 70 options. The fruitful ones were questions of feeling
(light, marks, deadline form, group form). The empty ones were side
variants of things he had already settled (sun path, dial, sliding
squares, five group blends where two answered it) and options the lead
could have cut by EYE.md alone.

Rules:
1. (Corrected by dictation 19.) Nothing is hidden. Every option is
   shown, sorted by the lead into three visible tiers: "önce buna bak"
   (highlighted, at most three), "benzeri" (differs little from one
   above; says from which) and "muhtemelen değil" (with the reason in
   one line). He may promote anything.
2. Anything EYE.md or the pool already answers is decided by the lead
   and only reported, never asked.
3. A question goes to Eren only if its answer changes what is built
   next; at most one per page. He reviews in batches: everything
   waiting is listed on ONE hub page (`sketches/review/`), newest
   first, each with what to look at and its question.
4. Once a part is decided it leaves the study track and is built into
   the skeleton. He then judges it in context, in one artifact.
5. A settled idea is deepened, not surrounded with alternatives.
6. Each published page is added to `docs/JOURNEY.md` (the trail).


### Rule added 2026-11-29 (after dictation 22 and message 23)
No visual-taste choice enters the skeleton before Eren has seen it as a
small sample. The lead may decide logic and bugs alone, never look.
Count is never a goal: few pieces, each finished.

### Assessment 2026-11-29 (asked in message 24)
Worked: study pages per object with likes/dislikes and reasons; the
skeleton as one place to judge in context; verbatim archive + ledger +
EYE; one long-lived maker for the skeleton; interrupt probes.
Went wrong: the lead put unseen taste choices into the skeleton (bead day
line, light-revealed surface, header height); breadth over finish (bot
variants, many props); pops never got their own study; too many options
per page; text-heavy pages.
Follow: docs/quality_gate.md in every brief; sample first, then the
skeleton; fewer pieces, finished.

### Parallel or serial (replaces the fixed "two Opus" habit)
Parallel when pieces do not share files and do not depend on each
other's result: separate studies, a thinker, QA on a frozen snapshot,
bookkeeping. Serial when they write the same files (the skeleton has
one writer) or when one needs the other's verdict or Eren's answer.
Ceiling stays four Opus at once. Do not parallelize variants of the
same question: that produced breadth without finish.

### When to run a skeleton pass (analysis 2026-11-29, asked in message 26)
Data (docs/runs.csv): skeleton work ≈ 4.3 M of ≈ 9.8 M tokens.
Paid off: the first build and pass 1 (structure, motion runtime); pass 5
(decided parts joined: only there did he see header height, work size
and flicker); 6b and 7 (root causes found by probes and QA).
Wasted: four themes (≈ 1.2 M; one survived as a base); pass 6a mostly
(bead day line, highlight switch, raised header: all undone in 6b) and
part of 5 (surface 6): every case was a taste choice he had not seen.
Rules:
1. A pass only integrates what he has already chosen in a study, or fixes
   measured bugs. Never explores a look.
2. One pass per batch of decisions, not per item; then one QA sweep on a
   frozen snapshot and one fix pass. No pass while his answer on that
   piece is pending.
3. Each pass ends with the full probe run and a "Technical state" line.
4. Same long-lived maker; briefs cite quality_gate.md and exemplars.md.

### No calendar plans (message 34, 2026-11-29)
Never give Eren a plan in days or weeks. Work continuously in a sensible
order, parallel where it fits, and finish piece by piece. Say what is
running and what comes next, not when. If something needs his machine,
ask for it at once.

### The skeleton is frozen after pass 10 (2026-11-29, message 36)
The browser skeleton is the design reference, not the product. Motion
polish in JS does not port. After pass 10: no more skeleton passes for
motion; changes there only to show Eren a design decision he must see.
Motion and fine craft continue natively in SwiftUI. QA sweeps get a time
cap in the brief (45 minutes) and report what they have.

### Two sessions, one branch (2026-11-29, message 44)
Files travel by git; instructions travel by message. To keep it safe:
- Ownership: the Mac session writes only under `ios/Offload/` and
  `ios/BUILD_LOG.md`; the cloud lead and its agents write everything
  else (`docs/`, `design/`, `sketches/`, `ios/OffloadCore`,
  `ios/OffloadKit`). If one side needs a change in the other's area, it
  asks by message; the owner of the area makes it.
- Always `git pull --no-rebase` before `git push`; never force-push,
  never rebase shared history, never reset.
- Small commits; push after each working step.
- A merge conflict means the ownership rule was broken: stop, do not
  resolve by guessing, message the other side.
- Generated files (`ios/Offload/Offload/Generated/`) are written only by
  `design/generate.py`, run by the cloud side.

### Do not ask Eren what the sessions can decide (dictation 46, 2026-11-29)
The Mac session asks the lead, not Eren. The lead decides. Eren is asked
only for what only he can do or give: a click needing his password or
Apple ID, his API key in the app, spending money, a taste judgment the
spec does not settle (and taste never blocks: build the spec's reading,
note it, move on). No external installs are proposed to him for
convenience: find the dependency-free way first.

### Token discipline (dictation 47, 2026-11-29)
Total spent matters, not whether work is parallel. Rules for both sessions:
1. Only the port. No side work (hub, journey polish, assistant stages,
   studies) until the app's surfaces pass parity, unless Eren asks.
2. Model by task: Opus for code that needs design judgment (native
   surfaces, core logic). Sonnet for extraction scripts, tokens,
   fixtures, QA sweeps, bookkeeping. Haiku for string catalogs and
   report tables.
3. Fresh agent with a pointed brief (exact files and sections, what is
   already known, the acceptance check) instead of resuming an agent
   whose context has grown large; never "read all the docs".
4. Batch: the Mac side collects everything it needs from the cloud for
   a whole step and asks once; the cloud answers once.
5. Reports: one per finished surface group, numbers and failures only;
   one contact sheet. The lead looks at an image only when a review is due.
6. The lead takes few, short turns: no narration of WIP commits, no
   restating what a report already says.
7. Before any run above ~200k tokens: one line on why it is needed and
   what would make it unnecessary. If a 20-line script or a direct edit
   by the lead does it, do that.
8. Verification stays: tests and compare runs are cheap; skipping them
   costs more later.
