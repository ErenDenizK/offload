# Mac build session: where it stands (2026-12-06 03:00)

Read this, then the top of docs/STATE.md, before anything else after a compact.

## On the phone
48cf747 (built 2026-12-06 04:06, installed 04:07 with his yes, local network): a976363 plus e885f00 (the pop's
flattened copy) and the Debug pop meter. Before that a976363 (built 2026-12-06 02:58, installed 02:59, NO_LAUNCH; the phone was quiet since 2026-12-05 16:33Z):
- 3cafe9d T97 #1: the rig draws at the display's rate; Geliştirici › "Bot 30 Hz" switch (off) for his comparison,
  delete after his word.
- dc36346 T97 #2: runTour waits for a just-placed thing's frame (NativeChoices.Tour.frameWait 0.6 s) instead of
  skipping the visit; devlog events tour-start / tour-visit-<id> / tour-cut / tour-end; the T80 row-move capture
  skips moves that only come from scrolling (the flood that pushed his turns out of the 300-file ring).
- 67da5a8 T101: devlog events speech-end {sinceLastWordMs, typed} and turn-shown {sinceLastWordMs,
  sinceSpeechEndMs, sinceSentMs}. Timestamps only.
Decision §68: installed before the measurement retake; the phone is the judge. TourVisitUITests and TourCutUITests
passed on the own simulator at 03:03 (correctness only; load was 140-395).

## Own simulator
4EB3200C-9BCD-483B-AA05-29CC0E62FB3D "Offload Mac 18 Pro" (iOS 27.2), created by this session. Use only it.
Never boot, reboot or shut 8D39622F or any other simulator this session did not create.

## In progress: ROUTE 1.3, the pop without dropped frames on the device (lead's brief 2026-12-06)
- Device runs 2026-12-06 03:29-03:36 (perf.pop, stone 0.5, his yes; files in the scratchpad only), frames > 16.7 ms:
  copy blurred 54/731, 41/750, 46/736; copy sharp 34/760, 40/753; no copy 14/805, 17/808, 22/790.
  Slow-frame times (73b6eae): with the copy, each close runs 0.2-0.3 s at 20-25 ms a frame; without it, not. One
  35-42 ms frame at each open is there with or without the copy (the pop's own build: not this brief's cause).
- Cause proven: the second home copy during the motion. The blur's own share is not clear (sharp copy ≈ blurred).
- Fix e885f00: the copy is flattened (drawingGroup) before its blur. Look: simulator screenshots match the old copy
  within run-to-run noise. Flattening after the blur, or in linear colour, brightened the blurred marks: rejected.
- Proven on the device 2026-12-06 04:07-04:09 (48cf747, his yes), frames > 16.7 ms of ~800: flat 14, 10;
  blur (before) 52, 27; flatpost 16. Flat is at the no-copy level (14-22): the copy's cost is gone. What is left is
  the one 30-40 ms frame at each open (the pop's own build), outside this brief's cause; told the lead.

## Waiting for his yes: ROUTE 1.3b, the one 30-40 ms frame at each pop open
- Probe pushed (831b688): `-popSkip head,talk,bot,hide` (Debug) and main-thread busy stretches > 8 ms in perf runs.
- Device run (he said "sonra", 2026-12-06): install HEAD, then perf.pop with -popSkip "" / hide / talk / head / bot /
  head,talk,bot,hide; read "slow" and "busy" at the opens (~1.4, 2.8, 4.2, 5.6 s). Then one fix, or explain and stop.
- After that: idle until his eye on the tour and the bot, or the T101 numbers.

## Later, not a gate (when `uptime` load is well under 10)
- Retake on the own simulator: -idleMeter with `-bot.30hz YES` and without; the four canned tour cases (scratchpad
  tourrun.sh: light sample, today = 2026-11-28; later = 2026-12-04; stack = no day); then the full UI suite.
  Every run of 2026-12-06 00:00-00:36 on 8D39622F is void (shared, load 107-138).
- T101: after ~20 of his turns on a976363, pull the devlog and send the lead aggregates only (requests per turn,
  ms per request, speech-end → sent → shown, tokens, cache reads, tool-then-words rounds). The pull at 03:00 held
  no turns (301 row-move events from 2026-12-05 16:33Z).
- Next native batch: from docs/ROUTE.md stage 1, only after the lead's brief.

## Waiting on Eren
- T80 #1 taps landing low after a talk: open; the capture (tap-hit-<key>, moves) is on the phone.
- The empty home's layout A or B (Geliştirici › Boş ev).
- The rest-rig proposal (ios/reports/rest_rig.md) and his music check.

## Standing rules
- Install only after the phone has been quiet 5 minutes (pull the devlog first); NO_LAUNCH; report the commit,
  stamp and transport; never drive his phone.
- The Mac is shared (docs/playbook/10_shared_brain.md, "Sharing one Mac between two projects"): only simulator
  4EB3200C; one build plus one test run at once; no simulator timing above a 1-minute load of 5; before a timed run
  announce a window of at most 10 minutes to the Eatmap session (session_01GwfTHSQnUobc2oMcf29nvp). Never touch
  their simulators or the unclaimed 8D39622F / 54FF96FC. Never call xcodebuild bare (build and test alike): run it
  through ios/scripts/xcode_slot.sh, two machine-wide slots shared with Eatmap, Offload's home slot 2; simulator
  video capture stays outside the slots, under the announced window. Test: ios/scripts/test_xcode_slot.sh.
- Native choices in Theme/NativeChoices.swift with ledger ids; values otherwise from Tokens.
- git: pull --no-rebase before push; never force, rebase or reset; commit trailer ErenDenizK + Claude.
- Talk to Eren in Turkish; code, comments, commits in English.
