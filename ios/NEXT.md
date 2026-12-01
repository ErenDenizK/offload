# Mac build session: where it stands (2026-12-01 14:35)

Read this, then docs/STATE.md, before anything else after a compact.

## On the phone
0af01e4, installed 2026-12-01 19:42 over the local network, NO_LAUNCH (phone quiet since 15:29Z): T91 batch: the
voice light's fast envelope, the picker (page still, bot follows, step button), the data paths (sample, blank, back,
erase) fixed with DataPathsUITests, Geliştirici in our parts.

## Pushed, not installed
Nothing.

## Waiting on Eren
- T80 #1 taps land low after a spoken talk: the ring is removed (§62); the event-tap / event-open-* devlog events stay. Analysed 2026-12-01 (14:37 pull, held turns 10:34Z): insets, home origin and height constant; both opens contain their tap; no global offset. Open question: the Dönem row moved 56 pt down within 3 s at a constant scroll after held-2 added a thing, and two taps just above it opened nothing. Next capture needs, per tap, the source it hit (or none) and every source's frame at that moment. Then pull the devlog and compare tap y with the source rects and insets. A pull at 12:50 had 11 tap events (2026-11-30 23:15Z) with no talk before them, so they don't show the bug.
- Device perf run: done 2026-12-01 13:24 with his yes (ios/reports/perf/device_2026-12-01.md). UI holds 120 Hz except the pop (12 % frames > 16.7 ms, blur copy); light GPU 2.2-2.35 ms only at idle clock, 0.7-0.9 ms while moving. Tour, stage, live rig and a finger scroll still unmeasured.

## Queue, in order (what is left)
Next: his look at blocks A-C on the phone. Waiting for his word on:
1. The rest-rig proposal (ios/reports/rest_rig.md): no change until he rules on the sketch's "Varlık" section.
2. His music keeps playing when a tick sounds (a37125b): his check on the phone.
Small opens: the light keeps one settle impulse at a time (prototype: a ring of eight).
Resolved: BottomZoneUITests' fast drags passed only thanks to Feedback's 235 ms lazy creation stalling the first touch;
Feedback is now made 0.4 s after launch and the test drags slowly (0ac721c's own commit, 2026-12-01).

## Done today (since 2ceb85d), all on the phone
Sound (ambient mixing, listen before the mic, held); Reduce Motion for a change of world; rest-rig and sound reports; media_log + record_flows.sh; VISUAL_ITEMS points at motion_coverage. Two-pile sign; deadline pop keeps its touches (PopDragUITests); squares in open stacks + -resetSample stack9; stage bot 1.5x with the text column; Worlds 1-5 (stone(0) parity, fullness slider, water + sand, curved light with GLSL parity p95 4.45 / 3.95, change of world on one spring); repeatable parity captures; the bot's line sideways out of the bot; the stage's wait phase (StageWaitUITests); the line leaves after 8 s (BotLineUITests); the light settles on events; marks on their centroid; the stage past's times, days and rows.

## Debug tools added today
-gallery parts.signs | light.only; -world / -worldFullness (app and Gallery); -worldFlip; -waitPhase; -resetSample stack9; -botStill in capture_sim.sh; ios/scripts/light_parity.py (open its page through a local server); ios/scripts/world_parity.sh.

## Standing rules
- Before any install, pull the devlog: if it shows a tap in the last 5 minutes, do not install; wait until the phone has been quiet for 5 minutes, unless he asks (lead, 2026-12-01, after 972375d closed the app under him).
- Two items, then install with NO_LAUNCH (ios/scripts/install_phone.sh or the same xcodebuild + devicectl), after pulling the devlog to see no turn is running; report the commit, the stamp and the transport (cable or local network).
- After each install, one line per item to the lead ("Offload"): "on the phone since <commit>" or "not yet".
- Never drive Eren's phone (launch, perf runs, typing) unless he asks.
- Native choices live in Offload/Theme/NativeChoices.swift with their ledger ids; values otherwise from Tokens; a missing one is a marked TEMP.
- Nothing tilts toward the z-axis; no hands.
- git: pull --no-rebase before push, never force, rebase or reset; commit trailer: ErenDenizK + Claude.
- Talk to Eren in Turkish, plainly; code, comments, commits in English.
