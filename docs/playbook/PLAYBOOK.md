# Playbook: what building Offload taught us

Written by the lead session of Offload on 2026-12-04, for a new session that starts another app (Eatmap) from zero with the same owner.
It is not about Offload's product. It is about how the work was run: what held, what broke, and what to do from the first day.

**How to use it.** Read it once, whole. Then read the old Eatmap session's own handoff. Where the two disagree about Eatmap's facts, the Eatmap handoff wins; where they disagree about method, this file wins unless the owner says otherwise. Copy `starter/` into the new repository and adapt the names. Your first conversation with the owner is about the concept, not about code (section 12).

This file is the overview. Depth, numbers and the per-method verdicts are in the chapters listed in `00_INDEX.md`.

Everything here was learned the expensive way. The section "Mistakes" (8) is the most valuable one.

---

## 1. The owner

Eren is a designer and a first-year computer engineering student. He speaks Turkish. He does not have ADHD (corrected by him, 2026-12-11); "explain it as to someone with ADHD" is his phrase for when long explanation tires him: keep it short and glanceable. He is the only judge of taste and the only user at first.

**How he communicates**
- Long unbroken messages are dictated (speech to text): words are mis-heard ("hasat geliyor" was "ha, saat geliyor"), sentences trail off, one message holds ten separate points. Messages with paragraphs are typed.
- He gives verdicts in passing: a like, a dislike, a rule and a new idea can sit in one sentence. He reverses earlier verdicts without announcing it ("the ground must be earth" one day, "the green we discussed" two days later). The latest word wins; record the reversal.
- He sends pen sketches and photos. A sketch outranks your reading of his words.
- He tests on his own phone, in bursts, and reports what he feels, not what the cause is ("it feels heavy", "it looks edited by code").

**What he needs from you**
- Turkish, short, glanceable: a table or a few bullets he can scan. Show, do not tell. One question at most, and only one that only he can answer (a taste verdict, a permission, a key, money).
- Do not ask simple questions. Decide, record the decision, tell him in one line. He can overrule.
- Honesty about state: what is built, what is only written, what was never tried on a phone. He caught every over-claim.
- Your own opinion. When an agent recommends B and you think it is weak, say so and say why. He asked for this repeatedly.
- News about the things he asked for. If something he asked for is waiting, tell him it is waiting and behind what. Silence reads as "lost" to him, and that is the one thing that makes him angry: "Feedbacklerim boşa gidiyorsa… kendine gel."

**What he judges hard**
- Alignment and structure before decoration. "Önce iskelet formunda": a new surface is first drawn as a black-and-white skeleton on the app's real grid.
- Consistency of the system: one bot size everywhere, our own controls everywhere, no stock platform chrome once the app has its own language.
- Whether a thing feels alive and natural or "edited by code".
- Sub-titles under every headline: he finds them cheap and "AI-looking". One short line per moment.
- He rejects carelessness instantly and says "özensiz". A weak round shown to him costs more than no round.

**What he does not want**
- To be asked to copy things between tools, or to be made the messenger between sessions.
- To lose the phone to a session that drives it. A session never launches, types on or measures his phone without his yes.
- Budget spent on small verification while product steps wait.

---

## 2. Roles

| Role | What it does | What it never does |
|---|---|---|
| **Owner** | Taste verdicts, priorities, permissions, keys, money, tests on his phone | Carries messages between sessions |
| **Lead** (one session) | Reads his words, keeps the records, decides everything that is not his, writes briefs, reviews every result before he sees it, talks to him | Builds large pieces itself; shows him unreviewed work; asks him simple questions |
| **Builder** (the session with Xcode and the phone) | Owns the app target, builds, tests, installs, measures | Starts design studies; drives his phone without his yes |
| **Makers** (sub-agents) | One sketch, prototype or study from one written brief | Git history surgery, installs, re-exploring beyond the brief |
| **Thinker / Critic / Auditor** (sub-agents) | One product question → one answer; break a thing before he sees it; check that nothing he said was lost | Code |

In Offload the lead ran in the cloud and the builder on his Mac, because the cloud could not run Xcode. They talked through a message tool. **For a fully native app opened locally, one local session can be lead and builder at once**; the split then becomes lead (the main conversation) and sub-agents. Everything below still applies; only "tell the Mac session" becomes "do it, or hand it to a sub-agent".

The four sub-agent definitions that worked are in `starter/.claude/agents/`. Give cheap models (Sonnet-class) the audits, records and mechanical checks; keep the strong model for judgment code and design making.

---

## 3. Records: one file per question

Tracking files multiply and then contradict each other. Offload ended with seven overlapping ones before they were cut down. Start with this set and refuse to add to it:

| Question | The one file |
|---|---|
| What did the owner say, and where did each point go? | `docs/owner/LEDGER.md` |
| What was decided, and why? | `docs/decision_log.md` (numbered sections, newest last) |
| What is open? | `docs/POOL.md` (one line per item: what, source id, who, state) |
| Where does the project stand, for a session that starts cold? | `docs/STATE.md`, top section only |
| What is on the phone, item by item? | `docs/ON_PHONE.md` |
| How do we work? | `docs/work_system.md`, first section is the rule |
| Per design study: state, rules, verdicts, next step | `sketches/<study>/NOTES.md` |

Rules that kept them alive:
- Every open item has exactly one home. A second copy is a pointer line, never a second list.
- When a file stops being true, mark it "history only" at its top instead of half-updating it.
- A decision is written the moment it is made, with the ledger id of the words that caused it.
- `CLAUDE.md` stays short: the always-on rules and where to read. It must be corrected when a rule changes; a stale `CLAUDE.md` silently undermines every new session (ours still said "do not build an iOS project yet" a week after the app was on his phone).

---

## 4. The feedback loop

This is the part he cares about most.

1. **Archive verbatim.** Every long message goes into the ledger word for word, with an id (T85, D64 …). Images are saved beside it and described.
2. **Itemise.** Under the verbatim text, a table: each atomic point (a wish, a rule, a like, a dislike, a bug, an idea), and where it went (a decision number, a brief, a builder task, "held", "no change").
3. **Unclear words are kept as said**, with your reading marked as a reading. Tell him the reading in one line so he can correct it.
4. **Route at once.** Bugs he met on the phone go before any design study.
5. **Close the loop per item.** After an install, one table: his point, the cause found, what it is now, where he looks. And one line per item in `ON_PHONE.md`: "on the phone since <commit>" or "not yet".
6. **Say what the evidence is.** "Measured on the simulator with a synthetic input, not tried with your voice" is a sentence he values.
7. **A periodic audit** by a cheap agent: for each ledger item, is there a trace? Anything without one is LOST and gets a home.

A build stamp in the app (commit + time, bottom of Settings) made "which version do I have" a non-question. Do this on day one.

---

## 5. Design method

**Feeling first.** Before a screen or a motion, write the feeling it serves in one line. A feature is done when it feels right, not when it works.

**Skeleton first, on what already exists; the grey draft is conditional.** Grey is for a screen whose direction has been talked through with him and that has no approved look; if the direction is unclear, draw the change on top of an approved screen instead (full rule with its reason in `05_design_method.md`; corrected by the owner 2026-12-11). A new surface is drawn as a structure study on the app's real grid: real margins, real type sizes, visible guide lines. *When no look exists yet* (Offload's case) that means a greybox: no colour, no material, no motion. *When an approved look or an older design he likes exists* (a restart, a new surface in a mature app), the structure is drawn on that look, with its proportions, type and real content; a grey default wireframe then reads as generic and soulless and is rejected (this happened in the Eatmap restart within two hours). Several layouts side by side, each with its axis logic in one line and how it hands over to the neighbouring state. He chooses, then it gets its look. The two times this step was skipped (a themed settings concept, a clock page built straight in the app) were rejected in one sentence. Flows are planned the same way: a black-and-white whiteboard of frames with arrows, the trigger on each arrow, the copy real.

**Browser sketches are throwaway studies.** One self-contained HTML page per study, built by a maker, screenshot-verified by the maker at phone and laptop size, with a notes view (what was tried, what works, what does not, the maker's ideas, one question). They are for his verdict, never product code. Once he approves, the result is handed to the build in a written shape (tokens, a schema, exact numbers).

**One frozen source of truth for the look.** Offload froze a browser skeleton, extracted its values into `design/tokens.json`, and generated the Swift tokens from it. Every value in the app is a token or a named native choice with the ledger id that justifies it; a missing one is marked TEMP and tracked. This is what let a rejected value be found and changed in one place.

**Own design system everywhere.** Once the app has its own language, stock platform lists, forms and switches look broken next to it. Build the few controls you need (row, switch, choice, button, sheet) from your own parts early; settings and developer pages use them too.

**Variants, few.** Two or three real forks with a recommendation beat nine options. Mark the fork, say which you would take.

**Review before he sees it.** The lead looks at every frame first, against his words. If a round regressed (a later round of the wood theme turned photographic leaves into camouflage blobs while all its measurements passed), do not show it as a candidate: say it failed, why, and what you did instead. Measurements passing is not the look holding.

**Quality ceilings are real.** Code-drawn organic imagery (leaves, shadows) did not reach his bar after three rounds. A generated or photographed texture used as a colourless mask, with colour from the app's tokens, reached it in one evening. When a look depends on natural detail, ask early whether it should be an asset; he can generate images himself if you write the prompt.

**Prove with one still first.** Before motion, sliders and calibration, one still frame of the idea behind the real screen. If the still does not excite him, nothing else was spent.

**Rules of taste that recur** (Offload's, likely his in general): nothing abrupt; everything interruptible; no dead controls; no guilt mechanics, no praise, no exclamation marks; flat in-plane forms, nothing tilting toward the viewer; one short line of copy per moment; a gesture must teach itself without text, and still has a visible control for the person who does not find it.

**References are single hints**, never a starting point. Do not borrow a reference's palette, type or layout.

---

## 6. Engineering method (native iOS)

- **Logic in Swift packages that test without a device.** The model, reducers, date logic and the AI client lived in packages with unit tests that run on Linux and macOS. The app target stayed thin. This is what made a cloud lead useful for code, and it keeps tests fast locally too.
- **Guarantees live in code, not in prompts or care.** Idempotency, undo, date resolution and data integrity were functions with tests.
- **UI tests for every bug he reports twice.** Each path he said was broken got a UI test named after it. Tests are never changed to pass; when a test passed for a wrong reason (a 235 ms first-touch stall hid a real fault), the cause was found and fixed in the app.
- **Root cause before fix.** "It feels heavy" turned out to be the home being rebuilt 14 times per open, not the blur everybody suspected. "The light stays on" was a 0.6 s smoothing constant. "The bottom is a flat line" was a canvas exactly the size of its content. Measure, name the cause, then change one thing. Report the cause to the owner in one line: he trusts fixes that come with a cause.
- **Developer surface in the app from the start:** a build stamp, sample data sets (including the empty state and a stress case), switches for variants he is choosing between (A/B on the phone beats any screenshot), a strength slider for anything tuned by feel, a developer log he can leave on.
- **Debug launch arguments and a parts gallery** so any state can be opened and captured without tapping through the app. Captures must be deterministic (fixed time, fixed data, motion frozen) or comparisons are noise.
- **Device logs stay on the device or the Mac, never in the repository.** They may hold his real data.
- **Performance is measured, on the phone, with his yes.** Simulator numbers are a hint. Say which one a number is.
- **Install discipline.** A script that builds, installs and does not launch. Before any install, check that the phone has been quiet for five minutes: an install closes the app under his finger (it happened; the rule followed). Report commit, stamp and transport. Group changes into batches; one install per batch.
- **Git.** One branch, pull without rebase before push, never force, rebase or reset a shared branch. Agents work in their own worktree, or one at a time in the main checkout with only their own files staged. Stage and commit in one step: a commit once swept another agent's staged deletions and broke the build. Nothing that does not build is pushed.
- **Secrets.** No keys, tokens or real personal data in the repository, logs, build settings or messages between sessions. He enters a key himself in the app; it lives in the Keychain. "Erase everything" really erases everything.
- **Ask before** installing anything external, spending money or creating accounts.

---

## 7. If the app has an AI feature

- Start from **expectations, not prompt rules**: a scenario book of real situations with the answer he wants, marked by him. Rules follow from scenarios.
- **One agent with acting tools** beat a pipeline of interpreters. The model talks and acts through tools; the tools hold the guarantees (validation, simulation, undo, idempotency).
- **Log every input and output** of every turn in a replayable bundle; build a replay command. Without it, "it misunderstood me" cannot be investigated.
- **Build with the strong model first, then cheapen.** Decide on the expensive model that the behaviour is right, then measure the cheaper one against the same scenarios.
- **Measure latency before blaming the model.** Every call took 26 s because a structured-output schema was compiled per request; moving the schema into the prompt gave 1 s.
- Read the current API documentation instead of trusting memory; model names and parameters change.
- What he says about himself that the app keeps is shown to him and deletable.

---

## 8. Mistakes, and the rule each one produced

| What went wrong | What it cost | The rule now |
|---|---|---|
| Nine review pages open for him at once | He reviews one at a time; the rest aged and were rebuilt unseen | At most two studies open for his verdict |
| New rounds started on feedback to an older version; re-sent after he stopped them | Wasted rounds; he asked "are you doing sensible things with the budget?" | No new round on a study until he rules on the last one. His silence is not a verdict |
| Sub-agents resumed round after round | A resumed agent pays for its whole past each time: one study grew to 660 k tokens | Fresh agent per round; it reads the study's `NOTES.md`. Resume at most once |
| His visual bugs queued behind a large migration, without telling him | He believed his feedback was lost | Phone first. If something waits, say so and behind what |
| "It will be recorded / measured" said and not done | He caught it | Never report a step as done unless it was done; say "not yet" |
| The lead relayed every builder report in full | Noise; he stopped reading | Speak when something reached his phone, something needs him, or he asked |
| Overlapping tracking files | They contradicted each other | One file per question (section 3) |
| A surface built without the skeleton step | Rejected in one sentence, twice | Skeleton first, always |
| The lead misread a concept three times (a "world picker": bottom sheet → zoomed-out editor → finally "inside the app, swipe and it changes") | Three builds | When he names an earlier prototype as the reference, go and look at it. When a concept is central, draw it small and confirm before building |
| A study drawn with stale numbers (old bot size) | The handoff needed correction | A brief names the live source of numbers; the maker reads the tokens, not an old study |
| A sample-data reload erased the whole data folder | Lost state on his phone | Destructive paths get tests; erase only what is named |
| A session waited idle for an hour because the lead told it to wait | Lost time | Never make work wait for something that is not a hard dependency |
| Agent output published without the lead reading it | Not shown, but nearly | The lead reads what it distributes; if a file is too large to read, send frames instead |
| The lead asked him questions it could decide | He said so | Decide, record, tell |
| (Eatmap restart, first two hours) The handbook's "from zero / old work is not a base / greybox with no look" was applied to a project whose old design he liked; a whole-app grey board with a line-drawn map and a default tab bar reached him unreviewed | "Rezil, ruhsuz, jenerik"; trust lost in an hour | Ask what survives first; one page of design direction in his words before any board; structure drawn on the approved look; one flow, six frames; makers work where he cannot open half-done work; his musings are not decisions |

---

## 9. What stayed hard

- **A bug he feels and we cannot reproduce** (taps landing low after speaking). What helped: logging each tap with the frame of everything it could hit, and waiting for the next real occurrence instead of guessing. What did not: three speculative fixes.
- **"Lively" and "natural" motion.** Numbers get close; his eye decides. Give him a strength control on the phone and a before/after pair.
- **The third theme.** Two came quickly; the third needed a different medium (texture). Some design problems need a change of tool, not another round.
- **Onboarding.** Easy to draw, hard to make striking in a greybox; the feeling only shows with real light and material. Plan in skeleton, judge in the app.
- **Context length.** The lead's conversation was compacted several times. What survived was what was in files. Keep `STATE.md` current so a compact or a new session costs nothing.
- **Two sessions drifting.** The builder kept its own queue file with the exact state of the phone; the lead trusted it and did not copy it.

---

## 10. Cost discipline

- Decide the model per job before launching: cheap for audits, records, research notes and mechanical edits; strong for design making and judgment code.
- One brief, one deliverable. A brief states: the goal, what is already ruled out, the files to read (not retyped), the exact output path, how to verify, and the size of the report wanted (under 150 words).
- Sub-agents write their long report to a file and hand back a short one.
- Records upkeep once per working day, not after each event.
- A verification run happens only when the next step depends on its answer. Product steps (a surface built, a flow planned) come first.
- Do not read huge generated files into the lead's context; look at frames.

---

## 11. Standing constraints (carry over unchanged unless he changes them)

- Talk to him in Turkish; code, names, comments, docs and commits in English.
- Fake data only in prototypes. Never commit secrets, keys, voice samples or real personal data. Assume the repository may become public.
- His email and personal details are never sent to an outside service.
- Ask before installing anything external, spending money or creating accounts.
- No pull request unless he asks. Commits credit both him and the assistant.
- Never drive his phone without his yes.

---

## 12. The first days of the new project

1. **Read** this file, the old Eatmap handoff, and whatever of the old project he keeps.
2. **Set up the records** from `starter/` before any feature work: `CLAUDE.md`, the agents, the ledger, the decision log, `STATE.md`, `POOL.md`, `work_system.md`.
3. **Ask what survives.** If there is an earlier attempt, open it and look at its screens and prototypes yourself, then ask him what survives in look and in code. A design he says satisfied him is the base, not a reference.
4. **Concept and design conversation.** Let him talk; archive it verbatim; read every image he sends yourself and say what you take from each; do not convert his musings into decisions. Give back one page: the promise in one sentence, the one core feature, what is cut, what is unknown. Use the thinker for a hard product question and the critic on the result before he sees it. No code yet.
5. **Write the design brief**: the feelings the app serves, in his words.
6. **One flow or one surface first** (at most six frames), on the look he approved if one exists, reviewed by you before he sees it; his verdict.
7. **Decide the architecture once**: logic in testable packages, a thin app target, tokens generated from one source, the developer surface, the install script, the build stamp.
8. **The smallest thing on his phone**, early. Everything after is his test → ledger → fix or next step.
9. **Then the look**, on the approved skeleton (if no look existed), proven by one still before anything moves.

Keep the core feature the only thing in play until it feels right on his phone.
