# T97: the bot's motion outside the talk looks low-frame; the placing tour does not show

For the native builder (a local session on the Mac). From the lead, 2026-12-05. Two items, one install.
Feeling served: the bot is alive and it visibly does the work ("every change has a visible cause").

His words (dictated): "botun hareketleri konuşma modu dışında kesiliyor gibi hissettiriyor, frame'i düşük gibi" ·
"botun hareket ederek [şeyleri] yerine yerleştirmesi bizim versiyonda yok. Direkt otomatik ekleniyor." ·
"Bunu sistem olarak çalışabilirsin ben feedback'imi vermeden."

Nothing below was built or run: the lead read the code only. Treat each cause as a hypothesis to prove first.

## Item 1: the bot looks low-frame outside the stage

Read: `ios/Offload/Offload/Home/BotView.swift:22` and `:108`. The rig is drawn by
`TimelineView(.animation(minimumInterval: BotRig.interval))` with `interval = 1/30`. So the breath, the blink, the
crouch (`antic`), the nod, the settle and the squash update 30 times a second on a 120 Hz screen, while the bot's
position (SwiftUI springs) moves at 120. The comment gives the reason: a full-rate Canvas over the pop's blur cost
~30 ms a frame on the simulator. The pop's bot is already held still (`PopHost.swift:261–277`), so that reason no
longer covers the home, the tour or the stage.

Do:
1. Prove it: log the rig's draw interval on the device build path (or the simulator at 120 Hz if available) at rest
   and during a tour flight.
2. Draw the rig at the display's rate wherever the bot is not under a blur (home rest, tour, stage). Keep 30 Hz, or
   still, only where a blur sits over it. Check that `rig.pose` eases by `dt` (it does: `min(0.1, dt)`), so the
   motion's speed does not change with the rate.
3. Measure before and after with `-gallery perf.<scenario>` (idle home 5 s; a tour) on the simulator; the idle home
   must stay at a full frame. Do not drive his phone for this.
4. Acceptance: rig draws ≥ 60 per second at rest and in flight; idle-home p50 unchanged; a developer switch
   "Bot 30 Hz" (off by default) in Geliştirici so he can compare in his hand; the switch is deleted after his word.

Also look, in the same pass, for a second cause: anything that makes the travelling bot itself step (the tour's
re-aim every 1/30 s in `flight(to:)` re-issues `withAnimation` only when the place moved by > 1.5 pt; confirm it
does not restart the spring each tick while the home scrolls).

## Item 2: the bot does not carry things to their place; they are just there

Read: `ios/Offload/Offload/Views/HomeView.swift:175–190` (placing starts), `:335–350` (stage closes without a
placing), `:353–460` (`runTour`), `:515` (`frame(of:)`).

Hypotheses, most likely first:
1. **A new plain row is skipped.** `runTour` sets `frozen = nil` (the home takes the new state) and, with no
   suspension in between, reaches `guard alive, frame(of: id) != nil else { continue }`. A brand-new row has not
   been laid out yet, so it has no source frame, the visit is skipped, and the thing arrives in the final sweep
   with no bot. A thing that goes into a closed stack survives, because the flight to the stack's title awaits
   first. That would explain why the earlier simulator check (things landing in "Bekleyen" and "Yarın") passed and
   his daily use (a thing for today) shows nothing. Fix direction: after `frozen = nil`, wait until the frame is
   reported (a few frames, bounded), then visit.
2. **A touch cuts it before it starts.** `tour.active` is set when placing begins, before the heard hold
   (1.3 s + 90 ms per row); the home's `DragGesture(minimumDistance: 0)` bumps `tour.cut` on any touch while
   active. A touch during the hold (he taps to leave the stage) makes `alive` false and everything lands at once.
   Decide: the cut should count only once the bot has left the stage, or a touch should shorten the hold, not
   cancel the visits.
3. **The turn does not end in `.placing`.** In `Session.swift:480–490` only a `.reply` with applied changes while
   on the stage gives `.placing`. A turn that ends with a question or a proposal, or that finishes after he left
   the stage, goes through `releaseOrFreeze`, which tours only if `talkRows` is not empty and Reduce Motion is off.
   Check with his device log which path his real turns take.
4. Things with no row on the home (a later day) are never visited (as the prototype). If most of what he says is
   for later days, he sees no tour. Decide with the lead whether the bot should at least go to the strip or the
   "ahead" stack's title.

Do:
1. Add a devlog event per tour (`tour-start` with ids, `tour-visit` per id with whether a frame was found,
   `tour-cut`, `tour-end` with how many landed in the sweep). Pull his device log first (allowed while locked; do
   not launch anything): it tells which path his last turns took, even before the new events exist.
2. Reproduce with `-cannedAI` for four cases: a new thing for today (plain row), a new thing into a closed stack,
   two things, a thing for a later day. Record each (`record_flows.sh`).
3. Fix what the evidence shows. Add `TourVisitUITests`: for the plain-row case the test reads the tour events and
   fails unless the bot visited the thing (visit with a frame, not a sweep).
4. Acceptance: in all four cases the bot leaves the stage, goes to the thing (or the agreed stand-in for a later
   day), the thing lands from the bot, the bot returns; a touch mid-tour still lands everything at once
   (`TourCutUITests` stays green); motion table for the pop unchanged.

## Rules for this batch
- One writer; small commits; each brief item names what it removes (the 30 Hz comment and constant if unused).
- Install once, both items together, `NO_LAUNCH=1`, only after the phone has been quiet for five minutes.
- Report per item: "on the phone since <commit>" or "not yet", what was proven, what is still a guess.
- Then rewrite `ios/NEXT.md`.

## Added 2026-12-06: the Mac is shared

Another project's agents run simulators on the same Mac. One of them rebooted simulator iPhone 18 Pro
(8D39622F) and tapped inside Offload around 00:05-00:20 on 2026-12-06; any run on it in that window is void.
Before a measured run: check `uptime` (the load was 90-150), use a simulator nobody else uses and name its UDID
in `ios/NEXT.md`, and discard a run whose touches or frames were taken under heavy load. Never boot, reboot or
shut a simulator this session did not create.
