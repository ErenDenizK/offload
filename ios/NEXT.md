# Mac build session: where it stands (2026-12-06 03:00)

Read this, then the top of docs/STATE.md, before anything else after a compact.

## On the phone
a976363 (built 2026-12-06 02:58, installed 02:59, NO_LAUNCH; the phone was quiet since 2026-12-05 16:33Z):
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
- The only device evidence (ios/reports/perf/device_2026-12-01.md, 83 of 670 frames > 16.7 ms) was taken on 1d7cf33
  (12-01 12:57), BEFORE 556d58b (13:47: the home copies built once per open/close, not every frame). The current pop
  has never been measured on the device.
- 80d828b adds `-popCopy blur|plain|none` (Debug): the copy blurred (as the app), sharp, or absent.
- Proof run (needs his yes each time; it opens the app on his phone for ~1 minute): install, then
  `-gallery perf.pop -world stone -worldFullness 0.5` with -popCopy blur, plain, none; pull Documents/perf_pop*.json.
  blur ≫ plain ≈ none → the blur; plain ≫ none → the second copy; all clean → already fixed by 556d58b.
- Then one fix that keeps the look (same blur, scrim, morph); if only a look change fixes it, stop and give the lead
  the options. Bundle its install with the next thing for his phone.
- Not in scope: tour, bot, settings (they wait for his eye on a976363).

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
  announce a window of at most 10 minutes to the Eatmap session (session_01GwfTHRnYtYK2RQAQqfScT1). Never touch
  their simulators or the unclaimed 8D39622F / 54FF96FC.
- Native choices in Theme/NativeChoices.swift with ledger ids; values otherwise from Tokens.
- git: pull --no-rebase before push; never force, rebase or reset; commit trailer ErenDenizK + Claude.
- Talk to Eren in Turkish; code, comments, commits in English.
