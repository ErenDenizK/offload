# Mac build session: where it stands (2026-11-30 19:47)

Read this, then docs/STATE.md, before anything else after a compact.

## On the phone
2ceb85d, installed 19:46 by cable, NO_LAUNCH, stamp "2ceb85d · 2026-11-30 19:46".
Per item, with ledger ids and since which commit: ios/reports/motion_coverage.md, "Eren's open visual items" (the one source for his visual items).

## Pushed, not installed
Nothing (2ceb85d holds everything).

## Uncommitted
Nothing.

## Queue, in order
1. D70 #3 Stage: find out why he sees no past panel (it shows only with ≥ 1 earlier exchange in this conversation, hidden by nothing else? conversation reset between stage openings?) and report; then port the prototype's wait phase (core.js `waiting()`): after the silence the mic goes off, the stage stays with "Dinlemeyi durdurdum…", the past fills the stage, the bot is the last item; tap the bot or speak to go on. The utterance is still submitted on silence.
2. D70 #4 Bot at rest: report what the rest rig does on the phone (breath, blink, gaze drift; anything held still for perf: the pop bot is still, TEMP `-popBotLive`); idle life at rest and in the pop; drop the still-pop-bot TEMP if the perf run says it is fine.
3. D70 #5 Two-pile sign: check against Tokens.Pile.pairSecondShift and the prototype; screenshot + numbers to the lead.
4. T76 #4 The floating line ("…", "Geri al") opens along the bottom from the bot toward the left at the bot's height, same plate; "Geri al" at the far end; leaves by retracting into the bot; long text wraps upward to two lines, never over the last row's tap area; keyboard closed only.
5. Sound report to the lead, three lines: what of Tokens.Sound plays today, what does not, what a port takes.
6. ios/reports/media_log.md + a dated recording per install outside the repo: not started; start with the next install.
7. Earlier list: light settle on events (Tokens.Background.Settle.kinds, gain 0.9), mark optical centring on the centroid (Thursday moon), times / day heading / heard rows in the stage past (times kept per log line in the app), "Geri al" line leaves after 8 s (timer paused while a finger is down or a tour runs; NativeChoices, D51 #11, D53 #7).
8. 120 Hz perf run on the phone (pop, strip, tour, stage, live rig): only when Eren says yes.
Also: update docs/VISUAL_ITEMS.md states from motion_coverage (lead asked; or point it at that section).

## Standing rules
- Two items, then install with NO_LAUNCH (ios/scripts/install_phone.sh or the same xcodebuild + devicectl), after pulling the devlog to see no turn is running; report the commit, the stamp and the transport (cable or local network).
- After each install, one line per item to the lead ("Offload"): "on the phone since <commit>" or "not yet".
- Never drive Eren's phone (launch, perf runs, typing) unless he asks.
- Native choices live in Offload/Theme/NativeChoices.swift with their ledger ids; values otherwise from Tokens; a missing one is a marked TEMP.
- Nothing tilts toward the z-axis; no hands.
- git: pull --no-rebase before push, never force, rebase or reset; commit trailer: ErenDenizK + Claude.
- Talk to Eren in Turkish, plainly; code, comments, commits in English.
