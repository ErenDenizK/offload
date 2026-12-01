> **HISTORY ONLY (2026-12-01).** Do not use as instructions. The plan is superseded by docs/STATE.md, docs/POOL.md and docs/handoff/README.md. See "How we work now" in docs/work_system.md.

# Plan — from prototype to the real app (rewritten 2026-11-29 after message 30)

The earlier plan (two-hour batch) is done; its history is in git.
Standing rules: docs/work_system.md (sample first; when to run a skeleton
pass; parallel or serial), docs/quality_gate.md, docs/exemplars.md.
Bot is parked (DL §43) except bugs.

## A. Close the prototype (design side)
1. QA3: two Sonnet bug hunts on `.qa3/snapshot.html` (v12): pops
   (`QA3_pops.md`) and bot + stage (`QA3_bot_stage.md`). RUNNING.
2. Core pass 10 (same iskelet maker a3be4f89ea2608ab7): fix QA3 findings
   at the root cause with general solutions (no per-case patches, no
   hard-coded offsets); eyes never left closed; a "gren" switch for the
   blur (off by default, for Eren to judge); then the full probe run.
3. Eren reviews; open taste items: day-bar window, header sentences,
   bot (parked), grain.
4. Freeze: write `docs/design_spec.md` from SPEC + decisions: tokens,
   type, radii, springs (stiffness/damping per motion), every surface's
   states. This is what the SwiftUI app is built from.

## B. The real app
5. DONE: `ios/OffloadCore` (pure Swift, 41 tests).
6. Reconcile docs with the core (op names, capture prompt, schema);
   rerun the 24 capture cases plus 10 command cases against Haiku with
   the new schema (needs an API key: his decision where it lives).
7. On his Mac/iPhone (he does, the lead guides step by step): ten voice
   recordings; speech engine bench (Apple API in our own stage vs a
   Whisper-class cloud model); bare device probe.
8. The slice: speak → words on the stage → things on home → bot line.
9. Follow-up commands, undo, offline queue; then the SwiftUI surfaces
   from the design spec, one by one.

## Order on the phone (message 37, DL §46)
Home feeling first: tokens → header + day sentence → strip + day bar → rows → light shader + surface → springs; then pop, work, groups, stage, bot. Each surface: build, Mac session screenshots, Eren's hand.

## Waiting for Eren
Header sentences; "haftaya salı"; planning limits (OPEN 19–22); where the
Claude key lives; main branch; Apple Developer Program (he will buy);
ten voice recordings.
