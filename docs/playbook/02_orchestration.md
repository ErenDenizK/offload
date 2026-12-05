# 02 Orchestration: how the work was organised, what it bought, what it cost

Source: `docs/work_system.md` (current rules on top, history below), `docs/runs.csv`, `docs/EVALUATION.md`, `docs/STATE.md`, `docs/eren/LEDGER.md`, `ios/NEXT.md`, `docs/SESSION_MESSAGES.md`, `git log`. "Inference" marks my reading, not a stated fact. Owner = Eren. Lead = the orchestrating session (in Offload a cloud session; in a local native project the main conversation). Project ran 2026-11-28 to 12-01 in earnest: 56, 193, 239, 72 commits per day; 562 commits total.

## 1. Shape of the organisation over time

**Day 1 (11-28), v0/v1.** One lead (Fable), Opus makers per prototype, Opus thinker/critic, Sonnet auditor/runner, Haiku for mechanical capture. Four `.claude/agents/` files (maker, thinker, critic, auditor). Ceiling "8 agents" was cut by the owner on day 1 ("a bit frightening") to at most 4 Opus at once, 5 hard limit.
- Bought: a skeleton (435k tokens, 53 min) reused by everything; a whiteboard of coded screenshots (209k, 19 min) that became the owner's review surface; ledger of 273 items with 6 lost statements recovered (Sonnet, 200k, 6 min); a critic that found 7 real holes in a model before any code (109k, 2 min).
- Cost: ~1.1M tokens on a workbench the owner abandoned and early prototypes of which only parts were kept; 10 recorded failures (borrowed look, tool before content, details lost between his words and summaries, makers re-solving structure, too many full prototypes, a stray stop killed five makers, technical track silently parked, questions piled up, test controls read as design, noisy commits).
- Signal behind the change: the lead's own context hit ~60% in hours; hand-backs were 700-900 words each.

**v2 (night of 11-28).** Built around four leaks: owner words to brief, maker work to lead's eyes, parallel makers hitting the same gap, lead context. Changes: two-layer reports (file + ≤150 words), one contact-sheet JPEG per piece, STATE.md rewritten every step, a per-round PACK.md (feeling, decisions, rejected, his quoted sentences, files allowed, check command), EYE.md (his taste as tests), critic then resume the same maker (max two passes, blocking items only), shared-gap lists batched into one fix, scripts for anything done twice, `runs.csv` per run.
- Bought: passes 2-4 of the skeleton cost 65-85k each instead of ~250k because one maker kept context.

**Budget review 11-29 (owner asked).** ~6M agent tokens spent; ~1.1M lost, ~1.2M expensive for what it decided (four full skins; a 0.25M material study would have decided most of it). Rules: study before build; one long-lived maker per code base; at most two agents at once by default; no critic/QA on a study, only on things that will be kept.

**Same day, further corrections.** Review load (9 study pages / ~70 options in ~3 hours; the empty ones were side-variants of settled things); "no visual-taste choice enters the skeleton before he sees a small sample" (pass 6a undone in 6b); skeleton frozen after pass 10 (browser motion polish does not port); QA sweeps get a 45-minute cap.

**Port phase (11-29/30).** Second session on the owner's Mac (builder), token discipline after the owner said "we spend about twice what the work should" (D47).

**Reset 12-01 (T84).** Owner: "are you doing sensible things for the budget? You started many jobs at once. Audit your own system." Lead's audit found: nine review pages open at once, rounds launched on feedback to older versions, agents resumed until huge (bot study ~250k to ~660k over five rounds; worlds to ~445k; cloud sub-agents ~5M tokens in a day and a half), work queued silently behind other work, Mac session idle an hour on the lead's order, seven overlapping tracking files, relaying every Mac report. Result: 12 rules at the top of `work_system.md`, history kept below it but marked non-binding.

**Rule to carry over:** change the system only on a measured signal (tokens, context fill, a lost statement), write the signal next to the rule, and put the current rules above the history. Expect to need the reset at ~day 3; schedule an audit at day 2 instead.

## 2. The lead

Does: understand the owner (reads his words raw, everything else distilled), write shared systems first (spec, contracts, packs), decide which question each agent answers, brief, review contact sheets, merge, decide, record, say little. May make a piece itself when taste is the whole point and a brief would lose it (key visual, bot character). Does not: write prototype code (v0 rule), relay every report, plan in calendar days (owner, message 34: "work continuously in a sensible order"), ask simple questions.

Context: ~60% full after the first long night (D8) even with orchestration; owner compacted by hand at convenient moments, and the lead prepared for it. Hand-backs of 700-900 words were the main drain; v2's file-report rule targeted that.
- Survived compaction: everything on disk. `docs/STATE.md` top section (rewritten at each compaction, "READ THIS FIRST"), decision log, ledger, `docs/PLAN.md` (written before he compacted for a multi-hour unattended stretch), scripts, runs.csv.
- Did not survive (evidence in STATE.md): the agent ids and which agents were running (STATE carries long "NOW (after message N)" lines of agent ids; after a container restart "older subagents can no longer be messaged; spawn fresh ones"); the toolchain in the container (/opt/swift survived once, "may vanish"); anything the owner said that was not yet archived (hence archive-before-plan). Inference: the STATE.md "NOW" lines became append-only and grew stale; the 12-01 reset replaced them with one rewritten section.
- Owner's fear after compaction (T23-03): lost craft. Answer used: git holds everything; lesson was taste decisions made without his eyes, not context loss.

**Rule:** the lead's state is a rewritten file, never a conversation. Rewrite STATE.md at each step; test it by asking "could a cold session continue from this?".

## 3. Sub-agents

Four types (`.claude/agents/`), all ending with the same reporting clause (full report to a file, ≤150 words back):
- **maker (Opus):** one sketch/theme/board/skeleton pass. Good at building inside a shared system; the most useful sentence in every report was "the weakest part, honestly". 36 maker runs ≈ 10.9M tokens logged, the bulk of spend. Failure: forks and breadth when run in parallel on the same question.
- **thinker (Opus):** one logic question, diverge five answers, question from three seats, merge, attack own answer, ≤900 words, text only. 110-137k, ~2 min. Converged answers; cheapest way to decide.
- **critic (Opus):** sees thing + EYE.md + owner words, never the maker's rationale; ends with three concrete rewrites, no praise. ~110k. Found 7 holes in the spread-work model; reviewed the AI architecture independently (`docs/research/ai_architecture_review.md`: 12 failure modes F1-F12 with file:line evidence, each tagged tuning vs structural; its verdict, one agent acting through tools instead of two brains with a classifier, was adopted as DL §54).
- **auditor (Sonnet):** itemises owner dictations and traces each to a home or LOST. 4 runs, 150-200k each, 3-6 min.
Plus unlisted roles used in `runs.csv`: qa (Sonnet sweeps: QA2 473 trials, QA3 pops 390k/59 min, QA3 bot 283k/64 min stopped by lead), builder (Opus, Swift core/kit/parity), records (Sonnet).

**Brief anatomy that worked** (`docs/playbook/starter/BRIEF_TEMPLATE.md`, v2 §2/§4): feeling served, the one question, what is decided and rejected with owner's quoted words, files that may be touched, check command, report format. Opus: goal, feeling, boundaries, check; no step list. Sonnet: exact inputs/outputs, steps, file to write, what not to touch, one worked output row. Haiku: one transformation, one schema, examples.
**A maker brief for anything he will see quotes his own sentences and attaches the images he sent** (ledger tables alone lose the design language: Eatmap restart, 2026-12-04), and the maker works in a place he cannot open until the lead has reviewed the result.
**Failed briefs lacked:** the owner's words (borrowed look, day 1), a shared system to work inside (makers re-solved structure), a stated stop condition (QA ran 64 min), and one-change scope (rounds that also re-explored). The pack replaced "read all the docs": makers had spent 100k+ tokens re-deriving decided things.

**Resumed vs fresh.** Day 1-2 rule: resume (a critic costs ~110k; a rebuild ~250k+; skeleton passes 65-85k resumed). By 12-01 the data reversed it: a resumed agent pays its whole past each round (bot study 250k to 660k in five rounds). Final rule: per-study `NOTES.md` (rules, verdicts with ledger ids, tried and dropped, build script location); each round is a fresh agent reading it; resume at most once, never past ~300k. Inference: resume wins while the context is all still relevant (one code base, consecutive passes); fresh wins once rounds branch on owner verdicts.
**Scope of that rule (corrected 2026-12-05).** The fresh-agent evidence is from browser design studies only. Product code was never built that way here: the native app had one long-lived builder working from a queue file, and the skeleton had one writer. A sister project that ran a fresh maker per round on a native code base (about 35 sub-agents in 14 hours) got re-reading, re-deriving, runs ending before the item that mattered, four copies of one component and 97 debug switches. For code: one standing owner per subsystem for the whole outcome, the only writer of its files, with a rewritten state file of at most a screen (outcome, what is on the phone, file map, how to run and check, approved invariants, tried and failed, TEMP list, next). Fresh agents work around it (reader, critic, verifier, deletion), and replace it only when it has been redirected twice or its context is past ~300k. Every brief names what is deleted; the lead reads the diff stat (added and removed) before accepting; an old/new switch has an owner and ends with the losing side deleted.

**Worktrees and the shared index.** Rule 9: each agent in its own git worktree, removed when done, "nobody stages without committing". The playbook records the cause: a commit once swept another agent's staged files because agents shared one index. I found no narrative of the incident beyond that rule (see gaps). Commit-on-stop hook also produced noisy history; accepted, big steps marked by pull request.

**Parallelism.** Ceiling 4 Opus (5 hard). What worked: separate studies, a thinker, QA on a frozen snapshot, bookkeeping, pieces with disjoint files. What hurt: four themes in parallel (~1.2M, one survived); variants of one question (breadth, no finish; owner D11-05); nine open pages. Interruption: a stray stop killed five makers (work survived because makers write files early). Final rule: parallel only if no shared files and no dependency on another's verdict or the owner's answer; the skeleton had one writer.

## 4. Model choice and cost

Lead: Fable. Opus: making, thinking, critique, judgment code. Sonnet: audits, QA sweeps, records, extraction scripts, mechanical edits. Haiku: single mechanical transformations.
- Cheap model good at: ledger itemising (273 items), pool rebuild (116 rows, 0 lost), QA sweeps with exact scope, records upkeep, a clean whiteboard row (114k/6 min) and directions page (96k/3 min). Haiku capture test: 21/24, nothing lost.
- Cheap model bad at: guessing what is unspecified ("does well what is specified"); records agents reported figures "not found in repo" rather than inventing (good). Owner on Sonnet: "may be a little slow" (T-item 6, noted, no work).
- Owner's budget remarks: D6 "8 agents is a scary number"; D8 quality first, "repeats are the real cost"; D14 we spend a bit too many tokens, evaluate losses; D47 we spend ~2x what the job needs, may hit the weekly limit, but sequential vs one big run is the same cost, only waste counts, "unnecessary expensive rounds"; T84 "audit your own system". He delegates optimisation to the lead in both sessions.
- Numbers: build 250-435k and 30-50 min; text run ~110k and 2 min; three text runs before a build is cheaper than one wrong build. `runs.csv` sums to ~16.9M tokens over 70 rows (inference: some rows are cumulative, and rows stop after 11-30 with only 3 records-upkeep rows: logging was abandoned while spend continued; the 12-01 audit still cites "~5M in a day and a half"). Tokens per kept result was the stated tuning metric; the `kept_by_eren` column is mostly "pending".
- AI product model, as a cost example: Sonnet in testing, Haiku for production, same cases on both; owner trusted Haiku ("do not underestimate it").

**Rule:** log tokens at spawn time (the notification gives them), or the metric dies in two days. State a ceiling and per-run purpose at the start of each stretch; one line of justification before any run over ~200k; a 20-line script beats a run.

## 5. Two sessions (cloud lead, Mac builder)

Ownership split: Mac writes only `ios/Offload/` (not Generated), `ios/scripts`, `ios/reports`, BUILD_LOG, NEXT.md, every phone install; cloud writes everything else, including `OffloadCore/Kit` and Generated via `design/generate.py`. Files travel by git (pull --no-rebase, never force/rebase/reset; conflict = ownership broken, stop and message); instructions travel by message. Mac asks the lead, never the owner (D46).
- What worked: batches as ordered lists ("T91 batch": voice light, picker, data paths, developer page, answered in one report with causes and tests); install reports as "on the phone since <commit>" per owner item; `ios/NEXT.md` as the one standing-rules/queue file for the builder after any compaction; a pre-install check (pull the devlog; no install within 5 minutes of his last tap, added after 972375d closed the app under him); `docs/SESSION_MESSAGES.md` (added 12-04) because the owner cannot see inter-session messages.
- What failed: Mac told to wait idle for a compact for an hour; owner's visual items queued behind AI migration for hours ("he believed they were lost"); drips (a message per report) and the lead restating full status for each; records drifting: STATE said phone at `a37125b`, NEXT `0ac721c`; handoff README listing built steps as to-do; ~35 rows say "on the phone" while none is an owner report (EVALUATION risk 1: installed is not tested); lead's design messages "held, unsent" (three) while the native session idled.
- Single-session mapping (inference): the "Mac session" is just a second worker with a different capability. Keep: ownership by directory, one standing-rules file, batches, per-item install lines, "never idle without a queue". Drop: the message log and relay rules unless you actually have two sessions.

## 6. Review and evaluation

- **Critic before the owner:** run per piece he will actually see; at most two passes; blocking items only go back. Day 1: 7 holes. Worth it for models and kept builds; v2 later said never on studies. USEFUL.
- **QA rounds on sketches:** Sonnet on a frozen snapshot, then one fix pass. QA1 33 findings (1 blocker, 11 major); QA2 473 trials, 0 blocker, 3 major; QA3 pops 6 major in 8 root causes; QA3 bot 8 findings. Caught real root causes (flicker, pop transformations). Cost 283-390k each and up to 64 min; capped at 45 min afterwards. USEFUL, with the cap.
- **Auditor over the ledger:** 4 runs at 150-200k; day 1 recovered 6 lost statements; pool rebuild found 0 lost of 116 rows, 29-51 stale ledger rows per run. ACCELERATED for trust; its real value was the owner's confidence that nothing is dropped.
- **Lead's self-audit (T84):** once, on owner request. Found the 7 leaks in §1. Should have run at day 2 on schedule.
- **Cross-session evaluation (`docs/EVALUATION.md`, 12-01):** Sonnet auditor, no builds, claims graded T/M/S/C. Caught 11 stale contradictions, "installed is read as tested", agent prompt 9k tokens against a 3-5k estimate, and that the idle phone had no queue. It then went stale itself (declared a snapshot). USEFUL, one-shot.
- **Independent architecture review:** see critic. ACCELERATED: it replaced a patch-per-complaint loop.

## 7. Decisions

Process: owner's message archived verbatim, itemised into LEDGER (ids D<n>-<k>, T<n>) with a home before work starts; decisions go to `decision_log.md` as numbered § entries cited from code (`NativeChoices.swift` carries ledger ids); lead decides, records, tells ("do not ask Eren what the sessions can decide"; he is asked only for a password, a key, money, or a taste verdict, one at a time, rest in `OPEN_FOR_EREN.md`). Thinker method: five divergent answers, three seats, merge, self-attack, one question only if truly his. Owner's own loop: "widen, trim, widen, trim".
- Reversals: handled by superseding in place (D6-02 8 agents superseded by D7-16 "at most 4"; review-load rule 1 "corrected by dictation 19": nothing hidden, tier instead; stage bot 1.5x: the owner said "fine" (T83), it was built, and he withdrew it after seeing it on the phone (T85 #1)). Failure: early decisions not marked superseded (DL line 68 "Subtle Liquid Glass" contradicted later); EVALUATION found that exact stale pair.
- Too early: taste choices in the skeleton before he saw a sample (bead day line, light-revealed surface, header height: all undone); pops built without a study (colour mismatch, QA3); full skins before a material study. Too late: the AI architecture (two brains) ran three days before the independent review; the budget audit came after 5M tokens; a cheap capture test (Haiku 21/24) was decided only when the owner asked about the technical side (D6-12).
- Rule: decide logic and bugs alone; show taste as a small sample first; mark superseded entries at the moment of reversal.

## 8. Records

Existed: STATE, POOL (`docs/POOL.md`, `docs/eren/POOL.md`), LEDGER, decision_log, handoff/README, VISUAL_ITEMS, `motion_coverage.md`, NEXT, OPEN_FOR_EREN, PLAN, PORT_BRIEF, JOURNEY, CONTENT_LOG, EYE, runs.csv, per-study NOTES.md.
- Earned keep: LEDGER + verbatim archive (nothing lost), decision_log, EYE.md (the lead's reviews missed what he saw at once), NOTES.md per study, NEXT.md (small, one reader), handoff table (designed vs built vs needs).
- Went stale: STATE "NOW" lines (append-only), PLAN, OPEN_FOR_EREN, VISUAL_ITEMS (duplicate), motion_coverage header, EVALUATION, runs.csv. Cause (inference): two or more files answering the same question, updated per event by different sessions.
- JOURNEY/CONTENT_LOG (owner's content wish): kept by a Sonnet "records" agent in a single pass at day end, 3 runs on 11-30; cheap and fine, but it is output for his content, not needed by the build.
- Final set: one file per question (table at top of `work_system.md`): said → LEDGER; decided → decision_log; open → POOL; designed-not-built → handoff/README; on phone → motion_coverage; Mac next → NEXT; cold start → STATE top; story → JOURNEY/CONTENT_LOG. Records upkeep once at end of day, by Sonnet.

## 9. Rhythm

Good day (inference from 11-29, 193 commits, 51 logged runs): owner dictates in batches, mostly at night or on the phone between tests; lead archives and itemises, plans with a stated budget, runs 2-4 agents on disjoint files, reviews sheets, publishes one artifact updated in place, answers with a short table (changed / not yet / he must do). Unattended stretch: a PLAN.md written before he compacts and sleeps.
Time lost: building before asking (≈1.1M); parallel variants; review pages piling faster than he judges (9 open at once); QA runs of an hour; the Mac idle on lead's say-so; installs interrupting his test; the phone idle from 23:40 with nothing queued; and "tested" meaning "installed" (several installs he opened and found "nothing new" in, T80; built is not seen, seen is not settled).

## Method → verdict

| Method | Verdict | Evidence |
|---|---|---|
| Lead never writes prototype code; orchestrates | USEFUL | context ~60% after one night even so |
| File report + ≤150-word hand-back | ACCELERATED | day 1 hand-backs 700-900 words each |
| One contact sheet per piece | USEFUL | lead reviews one image, opens frames only on doubt |
| PACK.md per round | ACCELERATED | makers had burned 100k+ re-reading; pack replaced it |
| EYE.md as tests | USEFUL | lead's reviews missed what owner saw at once |
| Critic before owner | USEFUL | 7 holes at 109k; worthless on studies (later rule) |
| Resume the same maker | USEFUL then WASTE | skeleton passes 65-85k vs 250k; bot study grew to 660k |
| Fresh agent + NOTES.md | USEFUL | adopted 12-01 after the growth data |
| Parallel Opus variants | WASTE | four themes ~1.2M, one survived |
| Parallel on disjoint files | USEFUL | separate studies, QA, bookkeeping ran alongside builds |
| Text loop before build | ACCELERATED | ~110k vs 250-435k per build |
| QA sweep on frozen snapshot | USEFUL | root causes found; 59-64 min runs needed a 45-min cap |
| Ledger + verbatim archive + auditor | ACCELERATED | 6 recovered day 1; 0 lost of 116 later |
| Many tracking files | WASTE | 7 overlapping files stale against each other |
| One file per question | USEFUL | adopted at reset; EVALUATION found remaining drift |
| runs.csv | NEUTRAL | logging stopped after 11-30; kept column mostly pending |
| Worktree per agent | PAINFUL BUT NEEDED | a commit swept another agent's staged files (playbook) |
| Batches to builder + per-item install lines | ACCELERATED | T91 batch answered in one report |
| Relaying each Mac report | WASTE | removed by rule 7/8 |
| Waiting/idle builder | WASTE | an hour idle, then 23:40 onward |
| Independent architecture review | ACCELERATED | replaced patch-per-complaint loop |
| Lead self-audit | PAINFUL BUT NEEDED | found 7 leaks, but only after owner asked |
| Cross-session evaluation | USEFUL | 11 contradictions, "installed is not tested" |
| Records upkeep once per day by Sonnet | USEFUL | 3 runs, cheap, honest about missing figures |
| Message log between sessions | NEUTRAL | added 12-04, no outcome yet |
