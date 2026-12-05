# Mac build session: where it stands (2026-12-06 00:40)

Read this, then the top of docs/STATE.md, before anything else after a compact.

## On the phone
0af01e4 (2026-12-01 19:42, local network, NO_LAUNCH): the T91 batch.

## In progress: T97 (docs/handoff/T97_bot_motion_and_tour.md), pushed, NOT installed
- 3cafe9d T97 #1: the rig draws at the display's rate (TimelineView .animation, no 1/30 minimum); Geliştirici ›
  "Bot 30 Hz" switch (off) for his comparison, delete after his word. FrameMeter reports botPosesPerSec;
  `-idleMeter` meters the home at rest 5 s (Documents/perf_idleHome.json).
- dc36346 T97 #2: runTour waits for a just-placed thing's frame (awaitFrame, NativeChoices.Tour.frameWait 0.6 s)
  instead of skipping the visit. Debug devlog events tour-start / tour-visit-<id> / tour-cut / tour-end;
  `-tourMeter` (perf_tour.json); `-tourProbe` (accessibility line "visit:<id> … swept:<n>") for TourVisitUITests.
  The T80 row-move capture now skips moves that only come from scrolling.
- Second cause looked at (reading only, not proven): flight(to:) re-aims every 1/30 s only when the place moved
  > 1.5 pt, and a withAnimation spring retargets keeping its velocity, so it should not restart.
- Hypothesis 2 (a touch during the heard hold cuts the tour) cannot happen: the home takes no touches while the
  stage is open (allowsHitTesting(!stageOpen)), and the hold runs with the stage open.

### Void, retake before install
Every simulator run of 2026-12-06 00:00-00:36 is void: simulator 8D39622F (iPhone 18 Pro) was rebooted and used by
another project's agent 00:05-00:20, and the load was 107-138. That covers: the rig rate before/after (16.8 →
~56-60 poses/s), idle-home p50, the tour runs' frame numbers, the four canned tour cases (before: today / two /
later skipped with swept 1/2/1, stack visited; after: all visited, swept 0), the recordings, and a full UI-test run
(4 failures in Settings/Picker/DataPaths tests).

### Next steps
1. Wait until `uptime` load is low (well under 10). Create an own simulator (never boot, reboot or shut one this
   session did not create): `xcrun simctl create "Offload Mac 18 Pro" com.apple.CoreSimulator.SimDeviceType.iPhone-18-Pro <runtime>`
   and write its UDID here. Use only it.
2. Retake: -idleMeter before (Bot 30 Hz on: `-bot.30hz YES`) and after; the four canned tour cases with
   scratchpad tourrun.sh (light sample, today = 2026-11-28; later = 2026-12-04; stack = no day); TourVisitUITests,
   TourCutUITests; then the full suite.
3. Install both items together, NO_LAUNCH, only after the phone has been quiet 5 minutes (pull the devlog first).
4. Report per item "on the phone since <commit>" and rewrite this file.

## Phone's devlog (pulled 2026-12-06 00:02)
Only 301 row-move events from his last talk (2026-12-05 16:33Z): all within 3.4-3.8 s of the turn while the scroll
moved 130 → 287 (the tour scrolling, so a tour did start). His turn records were pushed out by the capture's flood
(fixed in dc36346). Nothing from device logs goes into messages or the repository.

## Waiting on Eren
- T80 #1 taps landing low after a talk: open; the capture (tap-hit-<key>, moves) is on the phone.
- The empty home's layout A or B (Geliştirici › Boş ev).
- The rest-rig proposal (ios/reports/rest_rig.md) and his music check.

## Standing rules
- Install only after the phone has been quiet 5 minutes (pull the devlog first); NO_LAUNCH; report the commit,
  stamp and transport; never drive his phone.
- The Mac is shared: check `uptime` before a measured run, use an own simulator, discard runs under heavy load.
- Native choices in Theme/NativeChoices.swift with ledger ids; values otherwise from Tokens.
- git: pull --no-rebase before push; never force, rebase or reset; commit trailer ErenDenizK + Claude.
- Talk to Eren in Turkish; code, comments, commits in English.
