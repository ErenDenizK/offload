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
