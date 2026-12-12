# Method notes (Offload)

What this project learns about how to work. Folded into `docs/playbook/` at a pause; shared with the owner's other projects (`docs/playbook/10_shared_brain.md`).

## 2026-12-04: the whole-project review
- Evidence: `docs/playbook/02`–`09` (three extraction agents over the records, plus the lead's own chapters).
- Rule now: work rules 13–20 in `docs/work_system.md`.
- Applies to other projects: yes; sent to the "eatmap-restart" session.

## 2026-12-04: the handbook itself misled a restart
- Evidence: an independent review of the "eatmap-restart" session's first two hours (191 events read). The handbook said "from zero", "old work is not a base" and "greybox, no look"; that project had an old design the owner liked. The first board was a whole-app grey wireframe and reached him unreviewed: "rezil, ruhsuz, jenerik". Shares the reviewer assigned: handbook wording about 30 %, the session not weighing his design language about 25 %, the session not following rules it had read about 25 %.
- Rule now: ask what survives before anything; first deliverable is one page of design direction in his words with a reading of every image; structure is drawn on an approved look when one exists; one flow, at most six frames; his musings are working positions, not decisions; makers work where he cannot open half-done work. Handbook v2.1 carries these (BOOTSTRAP, PLAYBOOK §5/§8/§12, 01, 02, 03, 05, 09).
- Applies to other projects: yes.

## 2026-12-05: "fresh agent every round" was stated too widely
- Evidence: the eatmap-restart session applied it to a native code base and reported re-reading, re-deriving, four copies of one component and 97 debug switches after about 35 sub-agents in 14 hours. Offload's own data for the rule is from design studies; its code had one writer (skeleton passes 65–85k resumed against 250–435k fresh).
- Rule now: fresh agents for studies that branch on his verdict and for independent review; one standing owner per code subsystem; a rule is passed on with its evidence and its scope, never as a slogan. Handbook 02 §3 and 09 corrected.
- Applies to other projects: yes.

## 2026-12-05: thirteen changes, zero observations

An independent review of the other project's session found one pattern worth keeping here. A touch-feel fault was
"fixed" many times; every fix came from reading code and was checked with scripted simulator drags, while the only
instrument that shows the fault is the owner's thumb on the phone. Lessons for both projects:

- For anything felt under a finger, the first step is one recording of the failure on the device with its log,
  made cheap for the owner (always-on log, one gesture to mark "wrong"). No code before that.
- A different named cause every round is the signature of guessing.
- A simulator result is not reported when the bench is overloaded.
- The lead never adds a rule to the owner's requirement; the requirement is written once in his words.
- What works on his phone stays the default until he says otherwise.
- A "good period" judged with a mouse in the simulator says nothing about the phone.

## 2026-12-05: why feedback was written down and still not acted on (T99)

Eren asked whether the pool or the prompt-keeping is at fault. From the other session's own audit and the review:
the archive worked (his words were kept); the loss happened after it.

- A request was recorded but its pool row had no owner, so nobody built it (the largest group).
- A row was closed on a simulator result, never shown on the phone.
- A row was given to an agent whose box ended first; the remainder was carried, not finished.
- Advice from a peer was "adopted" by writing rules. Rules in prose are not checked; several were broken within
  hours. A rule only holds when something mechanical fails without it (a script, a test, a gate in the brief).

For Offload this means: a ledger row is not finished at "POOL"; it needs an owner and a way he checks it, and it
closes on the phone. Check `docs/POOL.md` for ownerless rows at the next quiet point.

## 2026-12-06: cap what reaches the phone, not what is said about it

Asked to judge another project's new rules for the owner's attention. What generalises, also for Offload:

- A limit on the lines of an install message hides the rest of the install. The limit belongs on the visible
  changes an install may carry (about three, one system), and the message lists all of them.
- Something he raised twice ships as the only visible change of the next install.
- He answers by free dictation about what he noticed. The lead maps that onto the items; a reply format is an
  offer, never a dependency.
- An a/b question needs both states on the phone behind a switch whose default is the last state he confirmed.
  A picture of one state beside a build of the other gets pictures taken for builds.
- "Unjudged" needs a way down or every count becomes noise: built, seen (he opened that screen on that build),
  settled (his word, or seen on two days of use with no remark); and a shelf life after which an unseen visible
  change is switched off.
- Taste is not a list of geometric properties. Test: would he notice it, and could he reasonably prefer it the
  other way? Behaviour rules invented by the lead fail this test most expensively.
- A queue of forty questions is a missing triage: decide and tell, turn into a switch, drop, or keep. Few survive.
- A rule budget: about ten in prose; a new rule replaces one or becomes a script. His attention is also spent
  when he has to read about the process.

## 2026-12-06 · Who reads the code and the documents (Eren, T106)

Everything written here is read by models, and capable ones. Consequences: write what a capable reader cannot
derive (the decision, the reason, what was tried and failed, the invariant), not what it can; fix the cause, not
the symptom. The lead's amendment: "comprehensive" means as far as the fault reaches, never further; a capable
reader is also capable of building too much.

## 2026-12-06 · The brain: design points accepted from the Eatmap lead (T106)

Accepted by the lead, all of them: a starter kit of WORKING tools (hooks, wrappers, lints) before any notes; every
commit that changes what he sees says so in one line and the install prints the list; entries proven by an incident
with a commit and carrying an expiry; the core page has a budget (one page, ten rules, one in one out); the inbox is
capped at ten lines; curation at milestones by a fresh session; his words and anything personal never enter; the
test is the first real project start, counted in questions the new lead had to ask him; the build is bounded to one
working session so it does not become a third project.

## 2026-12-06 · AvenoxBeyin read as the brain's container (T107)

Read-only review by an agent (code not run, not line by line; about 62k lines of Python installed). Default install
writes inside the vault plus one state directory with the search index; hooks are project-local; injected context
is 2,000 to 5,000 characters; no telemetry found; no hidden binaries. To set: the daily release check off, the
secret filter on (it is off by default). Optional parts that reach outside the vault and are a separate decision:
"Kapı" and the global bridge (edit the global client settings; they write nothing into a project repository),
"Yakala" (a launch agent and a global hotkey), "Jev" (sends prompts and note snippets to an outside service).
Sync is plain git to a private remote. Verdict: installable with those settings; start without the optional parts.
Audit record, by his own install-audit rule (2026-12-06): AvenoxBeyin, a local memory tool with hooks and skills,
source github.com/avenoxai/avenoxbeyin, audited version 3.21.0 at commit 5f74de8 (2026-12-05). The base install
registers one script (`.claude/scripts/beyin_v3_hook.py`) on six events (SessionStart, UserPromptSubmit, Stop,
PostToolUse on edits, PreCompact, SessionEnd) in the vault's own `settings.local.json`, so it acts only in sessions
opened in the vault folder. Not done: a read of every file (about 62k lines installed); publisher signals could not
be checked from the cloud session (he knows the author). Approval and install are his, on the Mac.

## 2026-12-06 · Three prompt rules at once traded three failures for three new ones

Prompt .2 added three rules in one step. The pass count stayed at 70 of 73, but the failures moved to worse kinds
(a proposal while he vents, a duplicate next to the thing he named). The count alone would have said "install".
Lessons: a prompt rule written for one failing case is too wide until it names the situation it is for; an eval
gate needs the kinds of failure, not only the count; the session that ran the evals judged better than the lead's
written rule and said so, which is what it should do.

## 2026-12-10 · On a small model, move rules from the prompt into code

Haiku passed 69 of 75; one added prompt rule fixed its case and the count fell to 67, with failures elsewhere
that the rule did not cause: the small model varies between runs more than a single 3-run pass can show. Lessons:
a count from one run is not a verdict on a small model (re-run the unstable cases several times); every failure
that a gate, a clearer view or a tolerant reader can prevent is fixed in code, where it holds for every model;
the prompt keeps only what code cannot know; and an eval expectation stricter than the product needs is itself a
fault.

## 2026-12-10: a fault seen only under load was not caused by load

- The picker bar that never appeared showed up while the Mac was heavily loaded, and load was the easy story. It reproduced at load 5 to 15. The cause was structural: a SwiftUI view wrapped in `if ... { content.modifier } else { content }` is two different views, so each change of the condition built a second home and faded the first out, and anything that opened during the fade opened in both.
- Rules kept: never branch a whole screen on state to add a modifier (apply the modifier with a value instead); a timing fault gets a log of appear and disappear events before a theory; "it only fails under load" is a place to look, not a cause; a dead end for the user gets a guard at once, and the cause is still found.


## A sketch he cannot open is not delivered (2026-12-12, T129)

Round 7 was sent to him as a loose HTML file, which does not run in the app, because publishing it meant reading the agent's file first and the lead skipped that. In the same message the lead announced its own choice of placement and had already ordered the native build, on two screenshots, before he had seen anything. He called the work senseless and poor.

- A sketch reaches him only as a published artifact, opened and checked by the lead at phone width first.
- The lead reads the page itself (not the agent's report, not two stills) before saying anything about it.
- A design study is his to judge: no native order from a sketch before his verdict. The lead may recommend, never pre-empt.

## Motion is shown moving (2026-12-12, T130)

He judged round 7 "senseless and poor" from a sheet of stills, and "exactly right" once he saw it play: the stills were sampled at the in-between moments, where anything in motion looks broken. Frame sheets are the lead's and the agents' checking tool. To him, motion goes as a playing page (a published artifact) or on the phone; a still only for a state that is meant to hold.
