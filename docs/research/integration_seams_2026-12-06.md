# Integration seams: where two working features meet and nobody decided (2026-12-06)

A code-reading review of the native app (kit `ios/OffloadKit`, core `ios/OffloadCore`, app `ios/Offload/Offload`), read at
the branch head of 2026-12-06. Nothing was built or run: **every finding is "read in code"**; nothing here is observed
behaviour. Owner: **core/kit** = the cloud lead's code, **app** = the Mac session's code. Verdicts: FINE, FAULT (wrong or
loses something), UNDECIDED (no code path decides it), UNKNOWN (cannot tell by reading; the observation that would tell is named).
"Pinned" names the test that holds the behaviour today; "none" means no test does.

## The ten that matter most

Ranked by harm: loses or corrupts his data > the app gets stuck > he is misled about what was held > cosmetic.

| # | Seam | What the code does (read in code) | Verdict | Smallest fix | Owner |
|---|---|---|---|---|---|
| 1 | Launch while protected data is locked (prewarm, or a launch before unlock) | `SnapshotStore.load()` maps *any* read error to `.empty` (`Persistence.swift:77`, `try? Data(contentsOf:)`); the file is written with `.completeFileProtection` (`:93`), so it is unreadable while locked. `AppModel.init` then starts an empty Session (`AppModel.swift:154-155`); the first `.appeared` returns `.persist` (`Session.swift:237`) and `run(.persist)` saves the empty snapshot over his file (`AppModel.swift:484`). Every thing he holds is gone. | FAULT (trigger UNKNOWN: whether SwiftUI's `App` init runs during prewarm while locked on iOS 26; log `UIApplication.isProtectedDataAvailable` and the load result in `init` on the phone after a reboot / overnight) | `load()` returns a distinct `.notYetReadable` when the file exists but cannot be read; the app does not create the Session (and never persists) until `protectedDataDidBecomeAvailable`, then loads | kit + app |
| 2 | Things with a time or a part of day, not done yesterday | `DayView.things` keeps a past `pickedFor` on today (`<=`) but a past `when` only on its own day (`DaySummary.swift:92`, `t.when.day == day`); `Views.waiting` takes only `schedule == .none` (`Views.swift:33`); `HomeData` builds today, picks, waiting and ahead from those (`HomeData.swift:98-145`); `AgentView.render` the same (`AgentView.swift:19-46`). An open "15:00'te annemi ara" from yesterday is on no part of the home and not in the agent's view. | FAULT, pinned: none | Decide "a passed time rolls into today as a fact" (as `pickedFor` does): `on(t.when.day)` for today in `DayView.things`, with the passed time shown as a fact | core |
| 3 | "Geri al" against time: a reply, a cancelled talk, hours later | `lastUndo` changes only when something applies (`Session.swift:441-444`, `:318`); a turn that only answers, a decline, a cancel leave it. `BotLineView` shows "Geri al" whenever `canUndo` (`HomeView.swift:668`), and the line comes back every time the stage closes (`:241`). He asks "bugün ne var?", the answer shows with "Geri al", he taps it: the add from an hour ago is taken back (an undone add removes the thing). Snapshot doc says undo "is for the moment after a placing" (`Session.swift:4`). | FAULT, pinned: none (`aVentChangesNothingAndIsAnswered` starts with nothing to undo) | Kit: clear `lastUndo` when a turn ends that applied nothing, on decline/cancel, and after a window (e.g. `TraceLog.undoWindow`); app: show "Geri al" only on a `.placed`/`.said` line of the change it undoes | kit (+ app) |
| 4 | "Bütün verileri sil" while a turn is in flight (off-stage retry or relaunch rerun; settings is reachable by a long press while the phase is idle) | `.eraseAll` does `self = Session()` (`Session.swift:340`) and the app `session = Session()` (`AppModel.swift:510`): `token` restarts at 0, the agent `Task` is not cancelled (`:479-482`). If he speaks before the old turn returns, the new call gets token 1 too; the old `.assisted(token: 1)` matches (`Session.swift:263`), applies the pre-erase turn's ops to the erased state (deleted things come back) under the new item's id, removes the new item from the queue, and the real answer is dropped. | FAULT, pinned: none (`emptyWordsAndCancel` erases with nothing in flight) | Keep `token` (and the queue's id counter) monotonic across `eraseAll`; app cancels the in-flight agent `Task` on erase | kit (+ app) |
| 5 | Offline (or no key, 5xx, timeout) with an older held item, then he says something new | `submit` puts the new words on stage (`stageHeldID`, `Session.swift:356`) but `startNextCall` runs the *oldest* item (`:363`). It fails with a `.hold` policy; `onStage` is false, so the phase stays `.thinking(new words)` with no call in flight (`:409-413`). In `.thinking` the stage's bot does nothing (`StageView.swift:188`), talk/key cannot start (`Session.swift:244`). The stage shows "thinking" until the network changes, a key is saved, or the app goes to the background and back. | FAULT (stuck), pinned: none (`offlineWordsAreHeld…` never asserts the phase after the second say) | In `receive`, a `.hold` failure while `stageHeldID` is set and the phase is `.thinking` turns the phase into `.held(words of the stage item)` | kit |
| 6 | A stored file from an older build | `OffloadState` is versioned with migrations (`Model.swift:240-269`), but the snapshot around it is not: `OfflineQueue`, `BotLine`, `UsageLog`, `TraceLog` (with non-optional `ops`, `rejections`, `dates`, `calls`) use synthesized `Codable` (`Session.swift:5-27`, `Trace.swift:7-75`). The trace is also written into the snapshot although the meter keeps its own copy (`Session.swift:217-218`). One renamed field makes the whole file `.unreadable`; it is moved aside (`Persistence.swift:83-85`), `AppModel.init` ignores that case and shows an empty home with no word (`AppModel.swift:155`); "Bütün verileri sil" later deletes the aside copy. | UNDECIDED (no policy for the wrapper), pinned: only damaged bytes (`StoreTests` `anUnreadableFile…`) | Decode the non-state parts leniently (`try?` each, defaulting), drop `trace` from the snapshot; the app says once that an older file was kept aside | kit (+ app) |
| 7 | Backgrounding while typing | `scenePhase == .background` calls `finishIfListening` (`OffloadApp.swift:65`) → `finishListening` → the typed engine's `stop` yields `.final(draft)` → `.finish` → the half-typed sentence goes to the agent and acts (`AppModel.swift:378-385, 407-409`). He leaves to copy an address; the unfinished line is placed. | UNDECIDED (the comment means speech: "nothing said is lost"; typed drafts were not decided) | While typing, background keeps the draft on the stage (stop, keep words, do not send) | app |
| 8 | A held turn retried while its "held" stage is still open | On a hold the item leaves the stage (`stageHeldID = nil`, `Session.swift:411`). The network watcher's `.retryHeld` reruns it; the result is now off-stage: a placing leaves the phase at `.held` (the stage keeps saying it is holding the words, `:484-489`), an ask or proposal is not shown because the phase is not idle (`:465, :475`; the agent is told "he was busy elsewhere"). | FAULT (misled), pinned: none (the offline test reloads a fresh Session before the retry) | Keep `stageHeldID` through a hold; clear it on dismiss | kit |
| 9 | What is held, and when it is tried again | Hold failures (`timeout`, `server`, `overloaded`, `rateLimited`, a request cut by suspension → `.offline`, `Agent.swift:369-375`) are retried only on `.appeared`, a network path change or a saved key (`Session.swift:239-240`, `AppModel.swift:189-191, 591`); with the network up and the app in front nothing retries. The held count is shown only on the Debug developer page (`SettingsView.swift:519`); set-aside words (`OfflineQueue.setAside`) are shown nowhere. A turn whose failure lands after `.appeared` (resume from suspension) waits for the next foreground. | UNDECIDED (misled about what is held), pinned: none | Kit: a retry after a short back-off for `timeout`/`server`/`overloaded`/`rateLimited(retryAfter)`; app: the held count outside the developer page | kit + app |
| 10 | "Bütün verileri sil": what is left | Erased: snapshot, aside copies, meter, evidence, request facts, devlog, key (`AppModel.swift:492-512`). Left: the export file `tmp/Offload.json`, a full copy of his things (`:618-622`); and an in-flight turn keeps writing its rounds and its turn bundle (his words, his whole start and end state) into the devlog after it was emptied (`DevLog.swift` `request`/`turn`, `Agent.swift:263-276`). UserDefaults settings stay (fine). | FAULT (misled about deletion), pinned: none for these two | Erase also removes `tmp/Offload.json`; cancel the agent `Task` before `DevLog.erase()` (same fix as #4) | app |

## 1. A turn in flight

| Case | What the code does (read in code) | Pinned | Verdict | Fix, owner |
|---|---|---|---|---|
| App to background mid-turn | Nothing stops the request; no background task. If the request ends with `networkConnectionLost` it maps to `.offline` → hold (`URLSessionTransport.swift:217-219`). If that lands after `.appeared` (resume) it waits (top #9). | none | UNKNOWN (whether iOS 26 fails or completes a `URLSession.shared` data task across suspension; devlog `transportError` after a lock during a turn) | see #9 |
| App killed mid-turn | Words were saved before the call (`Session.swift:354-359`); the next launch's `.appeared` reruns them off-stage. The conversation is not persisted (`:175`): a rerun short answer ("evet", "yarın") runs without the question it answered. | `aTurnIsNeverAppliedTwice` (no double apply) | FINE for the words; UNDECIDED for answers out of context | persist the conversation with the queue item, or tag the item as an answer and drop it, kit |
| Crash between apply and write | `receive` returns `.persist` first; the app runs it synchronously in the same `send` (`AppModel.swift:315-316, 484`). | `aTurnIsNeverAppliedTwice` | FINE | – |
| Network drops mid-turn | Any round's transport error fails the whole turn; the working copy is dropped; the retry starts clean. | `aFailureAfterActionsAppliesNothing…` | FINE (tokens paid twice) | – |
| Midnight during a turn | `now` is when he said it (`Session.swift:373`); the conversation goes stale by the said day (`Conversation.swift:87-91`). | `aConversationEndsAfterSilenceOrAtMidnight` | FINE | – |
| He opens a pop / changes things by touch during an off-stage turn | Rejected ops are dropped, the agent's sentence is replaced by the code's summary (`Session.swift:447-453`). But if the turn was a spoken "geri al", `result.undid` takes back `lastUndo`, which is now his tap, not the turn the agent meant (`:425-430`). | `thingsChangedUnderTheTurn…` (drop); the undo case: none | FAULT (narrow: undoes the wrong change) | apply `undid` only if `lastUndo` is still the `call.undo` the agent saw, kit |
| Off-stage ask/proposal while a pop, the overview or the picker is open | `guard onStage || phase == .idle` (`Session.swift:465, 475`): the pop is not a Session phase, so the stage opens over the pop. | none | UNDECIDED | app tells the Session it is busy (or holds the stage until the pop closes), app |
| Scrolls / world change | Turn result only touches state; the home re-lays. | – | FINE | – |
| Starts speaking again while thinking | `.startListening` ignored in `.thinking` (`Session.swift:244`). The key control's `beginListening(voice:false)` still starts the typed engine and sets `typing` (`AppModel.swift:369-376`); a later mic start is refused while that engine is `activeEngine` (`:461`). | none | UNKNOWN (whether the key control is drawn in the think phase; tap it while thinking, then the mic after) | `beginListening` returns early unless the Session entered listening, app |
| Key missing / wrong | `noKey` / `keyRejected` → hold; saving a key sends `.retryHeld` (`AppModel.swift:591`). | `Agent` tests for status mapping | FINE (but see #5 with two utterances) | – |
| Model answers after the timeout | 90 s per request, up to 9 rounds (`Agent.swift:91-93`): the stage can say "thinking" for minutes; a timeout drops the answer and holds the words. | `aFailureAfterActions…` | FINE (cost), UNDECIDED (no upper bound on a turn's wait shown to him) | a turn-level deadline, kit |
| Answer truncated (`max_tokens`) / refusal / malformed / 400 | `.keepOnStage`: set aside, "Tam anlayamadım" with "Tekrar"; dismissed, the words stay in `setAside` forever, unseen (`OfflineQueue.swift:42-46`). | `wordsThatCannotBeHandled…` | UNDECIDED (see #9) | – |
| Several held items placed one after another | Each off-stage: no tour, the line shows only the last, `lastUndo` holds only the last (`Session.swift:441-444, 484-489`). | `offlineWordsAreHeld…` (order only) | UNDECIDED (P7: a change with no visible cause) | tour the off-stage changes at the next idle moment, app; undo scope, kit |

## 2. The placing tour

| Case | What the code does (read in code) | Pinned | Verdict | Fix, owner |
|---|---|---|---|---|
| Thing in a closed stack | Flies to the title, sets `focus`, waits up to 0.6 s for the frame (`HomeView.swift:422-442`). | `TourVisitUITests` | FINE | – |
| Thing on a later day (ahead stacks, 1-6 days) | Same path through `stacks`. Beyond 6 days or a deadline-only thing: no row; the strip card `dl:` is used when present (`:545-548`), else the visit is skipped. | `TourVisitUITests` (later day) | FINE | – |
| Thing off-screen | Scrolls during the flight (`:446-449`). | `TourVisitUITests` | FINE | – |
| Thing gone by a second turn / an undo | `awaitFrame` returns nil after 0.6 s, the visit is skipped (`:442`). | none | FINE | – |
| He touches the screen | `tour.cut` → loop ends, the rest land in the sweep (`:131`, `:470-479`). | `TourCutUITests` | FINE | – |
| Reduce Motion | Placing tour runs with instant moves; a talk that ended in a question or proposal skips the tour (`:356`); a pop move skips the carry (`:84`). | none | FINE (inconsistent but harmless) | – |
| Two tours at once | Nothing guards `runTour`: a pop move during the first tour's fly-home starts a second; the first's completion sets `tour.bot = nil; tour.active = false` mid-second (`:489-492`). | none | UNDECIDED (cosmetic: the bot may vanish mid-flight) | one tour at a time (await or cut the running one), app |
| Off-stage placing (held retry, relaunch) | No `.placing` phase → no tour (`Session.swift:486`). | none | UNDECIDED (see §1) | app |
| Pop open when a tour starts | Only possible from an accepted offer/off-stage proposal; the tour flies over the open pop. | none | UNDECIDED (cosmetic) | app |

## 3. Undo, restore, drop

| Case | What the code does (read in code) | Pinned | Verdict | Fix, owner |
|---|---|---|---|---|
| Undo while a pop is open | The line (and "Geri al") is hidden while a pop is open (`HomeView.swift:143`). | none | FINE | – |
| Undo during a tour | Hidden while `tour.bot != nil`. | none | FINE | – |
| Undo long after / after a reply | Top #3. | none | FAULT | kit |
| Drop the last-but-one thing of a stack from its pop | The stack of one becomes a row (`HomeData.swift:124`); `close()` keeps the old frame when the source key is gone (`PopHost.swift:69`): the plate lands where the stack was. | none | UNKNOWN (cosmetic; drop one of two in a stack and watch the close) | – |
| Undo of a move to another day | `Reducer.undo` restores; no tour back. | `geriAlUndoes…` | FINE | – |
| Overview open | The line is not hidden by the overview (`HomeView.swift:143` has no overview term); undo changes the sheet's items live. | none | UNKNOWN (whether the line draws over the sheet) | – |
| Thing in an open pop removed (an off-stage undo of an add) | `PopContent` becomes nil; the scrim stays and a tap on it closes (`PopHost.swift:144-153`). | none | FINE | – |
| Offer answered by speaking instead of Evet/Hayır | `.startListening` replaces `.proposal`; `closeOffer` is never called, so the same offer returns at every `.appeared` that day (`Session.swift:242-247, 539-541`). `.appeared` also fires after Control Center or a banner (inactive → active, `OffloadApp.swift:63`). | none | UNDECIDED (cosmetic) | record the offer as shown when it is left by speaking, kit |

## 4. Persistence

| Case | What the code does (read in code) | Pinned | Verdict | Fix, owner |
|---|---|---|---|---|
| When state is written | On submit, every turn result, tap, undo, accept/decline, `.appeared` (`Session.swift`); not on dismiss or settle (no state change). | `StoreTests` | FINE | – |
| Write fails (locked >10 s after lock, disk full) | `try? save` swallows it (`AppModel.swift:484`); the queue item from submit survives, so a lost apply reruns at the next launch. | none | FINE (cost), UNDECIDED (no sign) | – |
| Read fails while locked | Top #1. | none | FAULT | kit + app |
| Older file | Top #6. | partly | UNDECIDED | kit |
| Offline queue item after relaunch | Reruns off-stage at `.appeared`, never twice (`appliedUtterances`). | `aTurnIsNeverAppliedTwice` | FINE | – |
| Delete everything while a turn is in flight | Top #4 and #10. | none | FAULT | kit + app |
| What erase removes | Snapshot, meter, evidence, request facts, devlog, key; not the export, not UserDefaults. | `DataPathsUITests` (data paths) | see #10 | app |

## 5. Day rollover

| Case | What the code does (read in code) | Pinned | Verdict | Fix, owner |
|---|---|---|---|---|
| Things with a time not done yesterday | Top #2. | none | FAULT | core |
| Bare-day things not done yesterday | `pickedFor <= today` stays on today (`DaySummary.swift:88-92`). | `HomeTests` | FINE | – |
| App open across midnight | `TimelineView(.everyMinute)` re-reads the clock (`HomeView.swift:60`), but `Reducer.settle` (works re-planned) and the opening offers run only on `.appeared` (`Session.swift:226-237`): yesterday's open shares stay unplanned until he leaves and returns; a turn meanwhile sees the unsettled plan. | none | UNDECIDED | send `.appeared` on `NSCalendarDayChanged`, app |
| Pop or stage open across midnight | Pop content reads `data.now` (live); a listening stage finishes normally with the new `saidAt`. | none | FINE | – |
| Two days in background | `.appeared`: settle, "passed while away" offer, held retries, a new conversation. `lastUndo` survives in memory (top #3). | `Offers` tests | FINE except #3 | – |
| Phone outside Istanbul's time zone | `Calendar.offload` is fixed to Europe/Istanbul (`Time.swift:156-160`); `Now`, the header, times and midnight all follow Istanbul, not the phone. | none | UNDECIDED (ROUTE stage 3: a stranger) | the phone's time zone, or a stored home zone, core |

## 6. Speech

| Case | What the code does (read in code) | Pinned | Verdict | Fix, owner |
|---|---|---|---|---|
| Mic or recognition refused | `start` throws; the stage switches to typing with a note (`AppleSpeechEngine.swift:52-53`, `AppModel.swift:536-541`). Revoking in Settings kills the app (iOS). | none | FINE | – |
| Recognition unavailable / model not downloaded offline | `downloadAndInstall` throws → `.unavailable` → typing (`:81-91`). The failure is named "Turkish" even when English is chosen (`:75-77`). | none | FINE (cosmetic naming) | – |
| Silence end while he still thinks | 1.8 s after a finished-looking phrase, 3 s otherwise (`AppModel.swift:549-567`). | none | UNKNOWN (his turns' `speech-end sinceLastWordMs` in the devlog) | – |
| Typed mixed with spoken | `switchToTyping` carries the heard words into the field (`:398-404`). | `StageWaitUITests` (wait) | FINE | – |
| His music | `.record` with no mixing: music pauses while the mic is open, resumes on `notifyOthersOnDeactivation` (`AppleSpeechEngine.swift:134-136, 175`). | none | FINE (a choice; record it in the decision log) | – |
| A phone call while listening | No `AVAudioSession` interruption observer: the tap stops, the silence timer of the last partial ends the utterance and sends the half sentence; with no words the wait phase starts. | none | UNDECIDED | on interruption, stop and keep the words on the stage unsent, app |
| Background while listening (voice) | Words so far are sent (`OffloadApp.swift:65`). Until the engine's async `stop` yields `.final`, the words exist only in memory. | none | UNKNOWN (whether the final arrives before suspension; lock the phone mid-sentence and check the queue) | – |

## 7. Language

| Case | What the code does (read in code) | Pinned | Verdict | Fix, owner |
|---|---|---|---|---|
| Three language sources | Agent reply language = the app's localization (`AppModel.swift:168-169`); speech = Settings › Ses ve dil, default Turkish (`AppleSpeechEngine.swift:59`); dates and numbers = `Locale.current` (`Words.swift:9-12`). English phone: he speaks Turkish, the bot answers in English; a German phone: English strings with German dates. | `CatalogTests` (strings only) | UNDECIDED | one decision: the bot answers in the language he spoke, or speech follows the app language; dates follow the app localization, kit + app |
| Mixed-language utterances | Dates read by `TableDateResolver(.mixed)`. Speech uses one locale, so English words in Turkish speech are heard as Turkish. | `MixedDatesTests` | FINE (dates), UNKNOWN (speech) | – |

## 8. Debug versus Release

| Case | What the code does (read in code) | Verdict |
|---|---|---|
| Held words count | Only on the Debug developer page (`SettingsView.swift:519`). Release: no place shows what is held (top #9). | FAULT (misled) |
| Developer log | On by default in Debug, off in Release, its switch Debug-only (`DevLog.swift:22-29`). No flow above needs it. | FINE |
| Sample days | `loadSample`/`removeSample` make a new Session with token 0 (`AppModel.swift:278-283`): the same late-answer collision as top #4, in Debug only. | FAULT (Debug only) |
| Clock offset, canned transport, T101 timestamps, probes | Debug-only and off the user's path. | FINE |
| Key entry | Settings › key page exists in Release (`SettingsView.swift:142-187`). | FINE |

## What could not be determined by reading

- Whether iOS 26 runs SwiftUI `App` init during prewarm with protected data unavailable (decides how likely #1 is).
- Whether a `URLSession.shared` request survives a short suspension or fails with `networkConnectionLost`.
- Whether the key control is drawn during the think phase (the stale typed engine in §1).
- How the close of a pop looks when its stack dissolves, and whether the bot's line draws over the overview sheet.
- Whether the silence windows cut him mid-thought on his phone (devlog `speech-end` numbers).
