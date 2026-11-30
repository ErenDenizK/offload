# Mac build session: where it stands (2026-11-30 23:10)

Read this, then docs/STATE.md, before anything else after a compact.

## On the phone
79d64ac, installed 23:09 over the local network, NO_LAUNCH, stamp "79d64ac · 2026-11-30 23:09".
Per item, with ledger ids and since which commit: ios/reports/motion_coverage.md, "Eren's open visual items" (the one source for his visual items).

## Pushed, not installed
Nothing.

## Uncommitted
Nothing (.claude/launch.json is a local server config for the light parity page, not committed).

## Waiting on Eren
- T80 #1 taps land low after a spoken talk: the diagnosis build (tap ring + event-tap / event-open-* in the devlog) has been on the phone since 3d049c5; no tap events in his devlog yet. Asked him whether the ring is under his finger. Then pull the devlog and compare tap y with the source rects and insets.
- The device perf run (120 Hz: pop, strip, tour, stage, live rig; and Worlds step 4's curved light: light + composite GPU ms at Q2 against 2.0 ms, hitches over a 10 s scroll, to design/reports/perf/): only on his yes.

## Queue, in order (what is left)
1. D70 #4 Bot at rest: report what the rest rig does on the phone (breath, blink, gaze drift; the pop bot is still, TEMP `-popBotLive`); idle life at rest and in the pop; drop the still-pop-bot TEMP if the perf run says it is fine.
2. Sound report to the lead, three lines: what of Tokens.Sound plays today, what does not, what a port takes.
3. ios/reports/media_log.md + a dated recording per install outside the repo: not started.
4. docs/VISUAL_ITEMS.md: sync its states from motion_coverage, or point it at that section (lead asked).
5. Small opens found on the way: the stage past's rows still wear the before-landing ring (prototype: the plain mark dot); the light keeps one settle impulse at a time (prototype: a ring of eight); Worlds 5's real picker and Reduce Motion for a change of world wait for the settings look.

## Done today (since 2ceb85d), all on the phone
Two-pile sign; deadline pop keeps its touches (PopDragUITests); squares in open stacks + -resetSample stack9; stage bot 1.5x with the text column; Worlds 1-5 (stone(0) parity, fullness slider, water + sand, curved light with GLSL parity p95 4.45 / 3.95, change of world on one spring); repeatable parity captures; the bot's line sideways out of the bot; the stage's wait phase (StageWaitUITests); the line leaves after 8 s (BotLineUITests); the light settles on events; marks on their centroid; the stage past's times, days and rows.

## Debug tools added today
-gallery parts.signs | light.only; -world / -worldFullness (app and Gallery); -worldFlip; -waitPhase; -resetSample stack9; -botStill in capture_sim.sh; ios/scripts/light_parity.py (open its page through a local server); ios/scripts/world_parity.sh.

## Standing rules
- Two items, then install with NO_LAUNCH (ios/scripts/install_phone.sh or the same xcodebuild + devicectl), after pulling the devlog to see no turn is running; report the commit, the stamp and the transport (cable or local network).
- After each install, one line per item to the lead ("Offload"): "on the phone since <commit>" or "not yet".
- Never drive Eren's phone (launch, perf runs, typing) unless he asks.
- Native choices live in Offload/Theme/NativeChoices.swift with their ledger ids; values otherwise from Tokens; a missing one is a marked TEMP.
- Nothing tilts toward the z-axis; no hands.
- git: pull --no-rebase before push, never force, rebase or reset; commit trailer: ErenDenizK + Claude.
- Talk to Eren in Turkish, plainly; code, comments, commits in English.
