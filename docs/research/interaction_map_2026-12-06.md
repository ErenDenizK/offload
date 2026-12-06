# Interaction map (2026-12-06)

Every touch the app answers today, extracted from the code by a read-only agent (nothing was run). The lead's
reading comes first; the full map follows unchanged.

## The lead's reading

**What the map shows.** The app has a simple grammar that was never written down, and a dozen places that break it.

The grammar, as rules (proposed; these become the test for every new surface):
1. A tap on a thing opens it. A tap on a container's title opens or closes the container.
2. A tap outside an opened thing or sheet closes it. Full surfaces (stage, settings, picker) close by their own one control.
3. A hold exists in exactly two places: the resting bot (settings) and "delete everything". Nothing else hides behind a hold.
4. Whatever answers a touch gives the same press: the squash and the touch-down haptic. Whatever does nothing gives neither.
5. An outcome (done, dropped, whole) has its contact sound and haptic wherever it is chosen, pop or stage.

Plain faults against those rules (no taste involved; smallest fixes, to be listed in the install message):
| # | Fault | Fix | Owner |
|---|---|---|---|
| I1 | Pieces in an open day of the past squash and tick, then nothing happens | no press feedback there (rule 4) | Mac |
| I2 | Rows during the world picker squash and tick while the pop is locked; the day bar scrub and the sheets are not locked while picking | no feedback and no sheets while picking | Mac |
| I3 | The stage bot in the thinking phase squashes and ticks, action is nothing | no feedback in that phase | Mac |
| I4 | "Geri al", the day bar's day cells and the export row answer without the common press | the common press (rule 4) | Mac |
| I5 | Choices on the stage (Evet, Hayır, Bırak, Kabul) have no outcome contact; the same choices in a pop have | the same contact (rule 5) | Mac |
| I6 | The pop cannot be closed by VoiceOver's escape; the sheets can | add it | Mac |
| I7 | The hold on the bot gives nothing at the moment settings opens | one selection haptic at the mark | Mac |
| I8 | Settings: the name and key fields ignore Return; "Dene" can be tapped again while checking | Return ends the edit (and saves the key); guard the check | Mac |
| I9 | The two example answers on the Bildirimler page are drawn as buttons and do nothing | drawn as plain text (the page itself is under decision, `docs/SCREENS.md` C) | Mac |
| I10 | `RowView` keeps a `pressed` state nothing sets | delete it | Mac |
| I11 | The strip's two sideways pans can both claim the same drag at its first change | make the claim explicit; observe on the device first | Mac |

Behaviour that is his to decide (he could prefer it either way), asked with the settings decisions, not before:
- Rows in the overview look like rows and do nothing. Lead's default by rule 1: a tap opens that thing.
- A slow tap on the bot (over 0.5 s) opens settings instead of listening. A stranger who presses deliberately lands in settings. Default: keep, lengthen the hold only if it happens to him.
- Settings has no visible entry on the home (decided, §59); the gear exists only in the stage's wait phase. Whether a stranger finds it is a first-run question.

To check, not yet a fault: what a Release build's default input engine is; and a pop opened from a source that is not a thing shows a sentence and no choices.

---

# INTERACTION MAP (read-only; from code)

All paths are relative to `/home/user/offload/ios/Offload/Offload/` unless noted. I found no `swipeActions`, `contextMenu`, `highPriorityGesture`, `MagnifyGesture`, pinch, double tap, `onKeyPress`, `keyboardShortcut` or `onHover` anywhere in the app target, `OffloadKit` or `OffloadCore`. No pinch or double tap exists. The only keyboard hooks are in `StageView.swift` (`submitLabel(.done)` and the newline-as-send trick). The only custom recogniser is `Theme/HorizontalPan.swift`.

## 0. Shared building blocks

| Element | Gesture | What it does | Where | Haptic / sound | Disabled when |
|---|---|---|---|---|---|
| `pressTap` (used by almost every tappable) | tap (`onTapGesture`) | runs the action | Theme/Press.swift:22 | none at tap-up | none (no disabled state) |
| `pressTap` | touch-down, tracked by `onLongPressGesture(minimumDuration: .infinity, maximumDistance: 8)` | squashes to 0.97 (`Tokens.Press.scale`) on the `press` spring. A move over 8 pt releases the press. | Press.swift:11-29, Generated/Tokens.swift:1269 | `Feedback.play(.selection)` at touch-down. This is a haptic only. `.selection` has no sound (Feedback.swift:121). | Reduce Motion: no squash, haptic stays. `Feedback.micListening` true: no haptic. Settings "haptics" off: no haptic. |
| `pressTap(hold:)` (only the resting bot passes it) | long press 0.5 s (`PressTap.holdDuration`), max distance 8 | runs `hold` | Press.swift:11, 23-26 | same touch-down haptic | same |
| `PressStyle` (menu buttons) | `Button` press | squash 0.97 only | Pop/PopHost.swift:455-460 | no haptic at press | none |
| `Button` default (Geri al, debug xmark) | tap | action | Views/HomeView.swift:669, Views/SettingsView.swift:560 | none | see below |
| Outcome contact (pop menu) | on choosing an outcome | `Feedback.play(contact(action))`: `.close` / `.closePart` give tick (haptic and sound), `.drop` gives drop, `.closeWork` gives whole, anything else gives selection | Pop/HomeWithPop.swift:135, 197-204 | tick, drop and whole have a WAV. 23:00-05:00 volume is −6 dB (Feedback.swift:128, SoundRules). `.held` falls back to the tick sound at night. | no sound within 0.25 s of the last sound (`minRepeat`) |
| `HorizontalPan` (UIKit pan) | sideways pan that begins only if \|vx\| > \|vy\| at the start | feeds `changed` and `ended` | Theme/HorizontalPan.swift:36-40 | none by itself | `enabled: false` turns it off. It always recognises alongside other recognisers (line 43). |

## 1. Home (the column)

| Element | Gesture | What it does | Where | Haptic / sound | Disabled when |
|---|---|---|---|---|---|
| Whole home scroll | vertical scroll (`ScrollView`) | scrolls | Home/HomeScreen.swift:95 | none | `scrollDisabled(picking)` (:103). The fixed copies (blurred, Gallery) don't scroll. |
| Whole home, any touch | `DragGesture(minimumDistance: 0)` simultaneous | `tour.cut += 1` ends a running tour | Views/HomeView.swift:131 | none | `including: .all` only while `tour.active`, else `.subviews` |
| Whole home, any touch or scroll | `DragGesture(minimumDistance: 0)` simultaneous | hushes the bot's line (`lineOn = false`) if the line has shown more than 0.4 s (`BotLineView.hushAfter`) | HomeView.swift:133-135, 705 | none | only if `lineOn` and not `tour.active` |
| Whole HomeView | `SpatialTapGesture` simultaneous | the light gathers at the touch (`LightInputs.touch`). It never takes the touch. | HomeView.swift:207-219 | none | not with Reduce Motion or Low Power |
| Whole home (when the stage is open) | `allowsHitTesting(!stageOpen)` | the home takes no touches | HomeView.swift:163 | n/a | stage open (phases other than idle; placing only while `showingHeard`) |
| Empty home (clock page, `ClockPage`) | none | no gestures. The bot is the only touch. | Home/HomeScreen.swift:67, 304+ | n/a | n/a |

### 1a. Header, day line, day bar

| Element | Gesture | What it does | Where | Haptic / sound | Disabled when |
|---|---|---|---|---|---|
| Header (date, sentence) | none | not touchable | Home/Header.swift (no gestures) | n/a | n/a |
| Day line (closed or open) | tap (`pressTap(scale: 1)`) | toggles the day line open or closed on the `stack` spring | Home/DayLineView.swift:52, HomeScreen.swift:149-150 | selection haptic at touch-down, no squash (scale 1). It is `.isButton` for accessibility (:49). | none |
| Day line entries | none | the rows are not separately tappable | DayLineView.swift | n/a | n/a |

### 1b. Strip (deadline strip)

| Element | Gesture | What it does | Where | Haptic / sound | Disabled when |
|---|---|---|---|---|---|
| "Teslimler" label and count | tap (`pressTap`) | opens the overview sheet | Home/StripView.swift:70 | selection haptic at touch-down | does nothing if `items.isEmpty` (the label is not drawn as touchable then) |
| Strip box (cards area and bar) | sideways pan (`HorizontalPan` `drag`), no minimum distance of its own; it begins only when the start is more horizontal | slides the strip card by card. Past the ends it rubber-bands at 0.3 (`rubberBand`). On release it settles to `(value + v * 0.18).rounded()` (`momentum`), with v sampled over the last 0.09 s. | StripView.swift:101, 264-280, Tokens.swift:569 | none | `enabled: !picking` (:279). It also ignores changes while `barPan` is true (:266). |
| Deadline card (`StripCard`) | tap (`pressTap`) | opens a pop from the card (`onOpen("dl:"+id, id)`) | StripView.swift:132, HomeScreen.swift:152 | selection haptic at touch-down | pop locked while the picker is open (`PopController.locked`, PopHost.swift:49-52). The tap still squashes and gives the haptic, then nothing happens. |
| End card "Hepsi" | tap (`pressTap`) | opens the overview | StripView.swift:134 | selection haptic | not guarded when `items` is empty, but the box is not drawn then |
| Day bar, a day cell | tap (`onTapGesture`) | slides to the first card on that day (`slide(to:)`, with the driver's velocity). Does nothing if no deadline falls on that day. | StripView.swift:199 | none (no press feedback, no haptic) | none |
| Day bar, whole bar | sideways pan (`HorizontalPan` `scrubGesture`, no hold) | scrubs the window across the days under the finger. On release it settles on the first deadline from that day on. | StripView.swift:206, 222-237 | `Feedback.play(.selection)` for each day crossed (:228) | no `enabled:` argument, so it stays active while the picker is open |
| Day bar, vertical drag | left to the page scroll | `gestureRecognizerShouldBegin` rejects it | HorizontalPan.swift:36-40 | n/a | n/a |

### 1c. Stacks (groups): closed and open

Applies to `groups`, `waiting` and each `ahead` day stack (HomeScreen.swift:180-198).

| Element | Gesture | What it does | Where | Haptic / sound | Disabled when |
|---|---|---|---|---|---|
| Closed stack title (plate, marks, name, count) | tap (`pressTap`) | opens the stack on the `stack` spring | Home/GroupView.swift:27, HomeScreen.swift:60 | selection haptic at touch-down | none |
| Open stack title | tap (`pressTap`) | closes it (same toggle) | same | same | none |
| Piece (closed stack) | none | pieces are folded into the title, hit-testing off, hidden from accessibility | GroupView.swift:40-41 | n/a | `allowsHitTesting(open)` |
| Piece (open stack; full, half or square form) | tap (`pressTap`) | opens a pop from the piece (`onPiece(id)` goes to `onOpen(id, id)`) | GroupView.swift:249, HomeScreen.swift:181 | selection haptic | pop locked while picking |

### 1d. Rows and pieces on the home

| Element | Gesture | What it does | Where | Haptic / sound | Disabled when |
|---|---|---|---|---|---|
| Row (today list, picks) | tap (`pressTap`) | opens a pop from the row | HomeScreen.swift:174, 184 | selection haptic | pop locked while picking |
| "Dün n şey kapandı" past line | tap (`pressTap`) | opens the past sheet | HomeScreen.swift:204 | selection haptic | not locked while picking |
| Section labels (Bugün, Önümüzde) | none | | | | |

### 1e. Work (pinned work) and its share

| Element | Gesture | What it does | Where | Haptic / sound | Disabled when |
|---|---|---|---|---|---|
| Work backing, closed or open (title and days band) | tap (`pressTap`) | toggles the work open or closed on the `stack` spring (`onBack`) | Home/WorkView.swift:237, HomeScreen.swift:59, 171 | selection haptic | none |
| Work day segments | none | the moving parts and segments have `allowsHitTesting(false)` | WorkView.swift:105-117 | n/a | n/a |
| Share row (under the work) | tap (`pressTap`) | opens a pop from the share (`onShare` gives `onOpen(share.id, w.id)`). The pop carries the work's band. | WorkView.swift:243, HomeScreen.swift:171 | selection haptic | pop locked while picking |

### 1f. The bot at rest (home)

| Element | Gesture | What it does | Where | Haptic / sound | Disabled when |
|---|---|---|---|---|---|
| Resting bot (bottom right) | tap | `model.beginListening(voice: true)` opens the stage (voice, or typing if the engine is `.typed`) | HomeScreen.swift:74, HomeView.swift:123, AppModel.swift:369-376 | touch-down selection haptic. Opening the stage then plays the `.listen` contact (sound, mic engines only) at the speech start (AppModel.swift:456). | `allowsHitTesting(onBot != nil)`. `onBot` is nil in the blurred copies, in the picker copies, and while `bot == 0` (pop open, stage open, travelling, tour, picker). |
| Resting bot | long press 0.5 s, max move 8 | `showSettings = true` opens Settings | HomeScreen.swift:74, Press.swift:11, HomeView.swift:124 | same touch-down haptic. Nothing at the 0.5 s mark. | same |
| Resting bot, VoiceOver | `accessibilityAction(named: "Ayarlar")` | same as the long press | HomeScreen.swift:79 | n/a | hidden when `onBot == nil` |
| Bot's line (bubble) | `DragGesture(min 0)` simultaneous | marks the line "held" so its 8 s clock waits (`lineHeld`) | HomeView.swift:681, 147-156, `lineLife` 8 s (NativeChoices.swift:24) | none | line shown only when no stage, pop, travel or tour |
| "Geri al" in the line | tap (`Button`, default style) | `model.send(.undo)` on the `settle` spring | HomeView.swift:669 | none | present only while `session.canUndo` |
| The line's text | none | no tap action. Any touch on the home hides it. | | | |

## 2. Overview (deadline sheet)

| Element | Gesture | What it does | Where | Haptic / sound | Disabled when |
|---|---|---|---|---|---|
| Blurred home and scrim behind the card | tap | `closeSheet` (the card returns into the strip on `pop`) | Pop/HomeWithPop.swift:117-118 | none | none |
| Space outside the card, inside the scroll view | tap | `onClose` | Home/OverviewView.swift:56 | none | none |
| The card (title, day heads, rows) | tap (`onTapGesture {}`) | swallowed (keeps the touch on the card) | OverviewView.swift:50 | none | none |
| VoiceOver | `accessibilityAction(.escape)` | `onClose` | OverviewView.swift:57 | n/a | none |
| Sheet scroll | vertical scroll, `scrollBounceBehavior(.basedOnSize)` | scrolls the card | OverviewView.swift:22, 60 | n/a | the content only takes touches when `sheet.target == 1` (HomeWithPop.swift:329) |
| Deadline rows (mark, title, hour) | none | no action. They look like rows. | OverviewView.swift:73-86 | n/a | n/a |

## 3. The past (sheet)

| Element | Gesture | What it does | Where | Haptic / sound | Disabled when |
|---|---|---|---|---|---|
| Outside the card, scrim | tap | closes | Home/PastView.swift:83, HomeWithPop.swift:118 | none | none |
| The card | tap `{}` | swallowed | PastView.swift:78 | none | none |
| VoiceOver | `.escape` | closes | PastView.swift:84 | n/a | none |
| Day stack title (past) | tap (`pressTap`) | toggles that day open or closed on `stack` | PastView.swift:56-60 | selection haptic | none |
| Piece in an open past stack | tap (`pressTap`), but `onPiece` is the default no-op | nothing happens | GroupView.swift:249, PastView.swift:56 (no `onPiece` passed) | selection haptic and squash | none |
| "Geçen hafta" / "Bu hafta" line | tap (`pressTap`) | flips `weeksBack` between 0 and 1 and closes all stacks, on the `menu` spring | PastView.swift:73 | selection haptic | none |

## 4. A pop (a thing opened) and each control inside

| Element | Gesture | What it does | Where | Haptic / sound | Disabled when |
|---|---|---|---|---|---|
| Scrim (the blurred home) | tap | `pop.close()` | Pop/PopHost.swift:148 | none | `allowsHitTesting(pop.isOpen)` |
| Plate and head (the card) | tap `{}` | swallowed. Per the comment, a tap or short drag on the card or talk does nothing, where it used to close the pop. | PopHost.swift:220-224 | none | none |
| Talk column (sentence, menu, "ya da söyle") | tap `{}` on its background | swallowed | PopHost.swift:226 | none | menu hit-testing only when `p > 0.5 && arrived` (bot reached 0.92 of travel), :234 |
| Pop's bot (in its slot) | none | `allowsHitTesting(false)` | PopHost.swift:274 | n/a | n/a |
| Menu part (outcome) | tap (`Button`, `PressStyle`) | `choose(action)` sends `.choose(id, action)` to the session, closes the pop, then plays a contact. Moving outcomes also start the bot's carry tour. | PopHost.swift:382-393, HomeWithPop.swift:132-138, HomeView.swift:82-120 | tick (done, part), drop (drop), whole (whole work), selection (others, restore, new date, move). No haptic at touch-down (a Button, not `pressTap`). | `opacity` 0 until `shown`, and hit-testing off until arrived. The menu is empty for a non-`.thing` kind (Home.swift:242). |
| Menu part with a sub-menu (Daha az, Bugün değil, Tümü) | tap | opens the sub-menu on the `menu` spring (`path.append`) | PopHost.swift:383 | none | none |
| Menu head (quiet header of a sub-menu) | tap (`Button`) | back one level (`path.popLast`) | PopHost.swift:367 | none | shown only inside a sub-menu |
| Menu | nothing else | no swipe-to-go-back and no drag | | | |
| Pop (no gesture, system) | Reduce Motion, VoiceOver | no `accessibilityAction(.escape)` on the pop | PopHost.swift | | |

## 5. Stage, by phase

Shared (Stage/StageLook.swift and Views/StageView.swift). `StageView` wires `onKey`, `onTalk`, `onBot` and `onSettings` (StageView.swift:27).

| Element | Gesture | What it does | Where | Haptic / sound | Disabled when |
|---|---|---|---|---|---|
| Stage bot (left, level with the line) | tap (`pressTap`) | `StageView.bot()`, see the phase rows below | StageLook.swift:207, StageView.swift:183-191 | selection haptic at touch-down (none while the mic listens) | `drawsBot` only controls opacity. The tap is on in every phase. |
| Keyboard control (clay circle) | tap (`pressTap`) | `StageView.key()` | StageLook.swift:463, StageView.swift:168 | selection haptic | `allowsHitTesting(controlsOn)` (:233), controls on only in listen, speak, typing and wait |
| Mic control | tap (`pressTap`) | `StageView.talk()` | StageLook.swift:464, StageView.swift:174 | selection haptic | same |
| Gear control | tap (`pressTap`) | opens Settings (`onSettings`) | StageLook.swift:457-459 | selection haptic | drawn only in the `wait` phase and only if `onSettings != nil` |
| Past panel (above the lyric) and ask column | vertical scroll, `defaultScrollAnchor(.bottom)` | scrolls the earlier talk | StageLook.swift:259, 371 | n/a | past panel only when `!columnMode` and `past` is not empty |
| Everything on the stage | no outside tap, no swipe | none | | | |

Per phase:

| Phase | Bot tap | Keyboard tap | Mic tap | Return key | Where |
|---|---|---|---|---|---|
| listen (voice, nothing said yet) | `cancelListening()` (stage closes) | `switchToTyping()` | `stopListeningAndStay()` goes to the wait phase | n/a | StageView.swift:168-190 |
| speak (words heard) | `finishListening()` | `switchToTyping()`, keeps the words | `finishListening()` | n/a | same |
| typing | empty draft: `cancelListening()`; else `finishTyped()`, which calls `finishListening()` | refocuses the field | `beginListening(voice: true)` (switch back to the mic) | `submitLabel(.done)`. The field is vertical (`axis: .vertical`), so Return inserts "\n", the code removes it and calls `finishTyped()` (StageView.swift:150-153). | StageView.swift:143-165 |
| think | no action (the `.thinking` case is `break`), but it still squashes and gives the haptic | controls hidden and hit-testing off | same | n/a | StageView.swift:188 |
| wait (mic stopped, past visible) | `send(.dismiss)` (closes the stage) | `beginListening(voice: false)` | `resumeListening()` | n/a | StageView.swift:174-189 |
| ask (held, notPlaced, unclear, proposal, assistant) | `send(.dismiss)` | hidden | hidden | for notPlaced and unclear the field is editable, Return calls `resend(draft)` | StageView.swift:51-57, 158-164 |
| ask choices (`MenuView`, stage inset) | tap (`Button`, `PressStyle`): closures for Kapat, Tekrar, the answers, Evet, Hayır, Bırak, Kabul. `choose` is a no-op here. | | | | StageView.swift:63-91, StageLook.swift:178, 347. No outcome contact (no tick, drop or whole). Selection or sound only if the closure triggers it elsewhere. |
| heard (placing) | `send(.dismiss)` | hidden | hidden | n/a | closes on its own after `heardHold` (1.3 s + 0.? per row), Tokens.swift:750-751, HomeView.swift:196-199. `.land` contact plays at its start (HomeView.swift:188). |
| Idle or placing after showingHeard | stage not drawn | | | | |

Other stage facts:
- `armWait`: with the voice engine and nothing said for `waitAfter` = 2.0 s, the mic goes off and the phase becomes wait (AppModel.swift:32, 424-433).
- Backgrounding the app while listening finishes the utterance (OffloadApp.swift:65).
- `Feedback.micListening` mutes all haptics and sounds while the mic really listens.

## 6. Settings (opened by bot long press or the stage gear; full-screen overlay)

Root (Views/SettingsView.swift).

| Element | Gesture | What it does | Where | Haptic / sound | Disabled when |
|---|---|---|---|---|---|
| "Bitti" (top right, always) | tap (`SetButton`, `pressTap`) | closes Settings | SettingsView.swift:57 | selection haptic | none |
| "Geri" (top left, only on a sub-page) | tap | pops the page stack | :53 | selection haptic | root page: not drawn |
| Page push or pop | none | no edge swipe back, no drag to dismiss | | | |
| Row "Ortam" | tap (`SetRow`) | closes Settings and opens the world picker | :95, HomeView.swift:255 | selection haptic | none |
| Rows "Bot", "Bilir", "Bildirim", "Ses", "Veri" | tap | push a sub-page | :97-101 | selection haptic | none |
| Row "Geliştirici" | tap | pushes the developer page | :103 | selection haptic | DEBUG only |
| Note "Buraya bota basılı tutarak da gelebilirsin" | none | text only (describes the long press) | :106 | | |

Sub-pages.

| Page, element | Gesture | What it does | Where | Haptic / sound | Disabled when |
|---|---|---|---|---|---|
| Bot, name field | `TextField`. No `onSubmit`, no `submitLabel`. Truncates to 16. | edits the stored name | :152-158 | none | none |
| Bot, "Konuşkanlık" segment | tap on an option | sets `botTalk` | :160, ClaySegment :467 | selection haptic | none |
| Bot, "Claude anahtarı" row | tap | pushes the key page | :162 | selection haptic | none |
| Key, field | `SecureField`. No `onSubmit`. | edits the key text | :179 | none | none |
| Key, "Kaydet" row | tap | `model.saveKey` and clears the field | :185-188 | selection haptic | does nothing if the text is blank |
| Key, "Dene" row | tap | `model.checkKey()` | :190 | selection haptic | shown only if `hasKey`. No guard against `isChecking`. |
| Key, "Kaldır" row | tap | `model.removeKey()` | :193 | selection haptic | shown only if `hasKey` |
| Bilir (knows) | none | text only | :202-209 | | |
| Bildirim, switch | tap (`ClaySwitch`) | toggles the stored flag (nothing sends yet) | :217, ClaySwitch :444 | selection haptic | none |
| Bildirim, two examples (their choice chips) | none | chips drawn in clay but no action | :221-225, SetExample :397-403 | n/a | dimmed to 0.4 when the switch is off |
| Ses, language segment | tap | switches the speech locale | :240 | selection haptic | none |
| Ses, "Sesler" and "Titreşim" switches | tap | toggle sounds or haptics (they gate `Feedback.play`) | :247-248 | selection haptic (the haptic switch changes the very haptic that plays) | none |
| Veri, "Dışa aktar" | tap (`ShareLink`, `.plain` style, no `pressTap`) | opens the share sheet with the export file | :264-267 | none | none |
| Veri, "Sil" row | tap | toggles `erasing`, which shows the sentence and the hold piece | :268-271 | selection haptic | none |
| Veri, hold piece | long press 1.5 s (`holdToErase`, `onLongPressGesture(minimumDuration:pressing:)`). A cream fill runs for 1.5 s while held. | `model.eraseAll()` then closes Settings | :480-494, NativeChoices.swift:95 | none (not a `pressTap`) | shown only when `erasing`. Releasing early resets the fill. |

## 7. World picker (the home becomes the editor)

| Element | Gesture | What it does | Where | Haptic / sound | Disabled when |
|---|---|---|---|---|---|
| Home, sideways drag | `DragGesture(minimumDistance: 10)` simultaneous (`PickerSwipe`). The first move decides the axis. | swipes between worlds. It commits if \|p\| > 0.35 of the width, or the predicted fling > 0.6, and the direction matches. Otherwise it springs back. With no neighbour it rubber-bands at 0.15. | Views/WorldPicker.swift:204-206, 90-125, NativeChoices.swift:109 | none | `including: on ? .all : .subviews`. On only while `model.picking`. |
| Home, vertical drag | same gesture | sets the fullness: the drag over 0.6 of the screen height runs 0 to 1, up is fuller | WorldPicker.swift:103, NativeChoices.swift:119 | none | same. The home's own scroll is off (HomeScreen.swift:103). |
| Opening and after the first swipe | automatic nudges (a 0.18 sideways nudge, then a 0.1 fullness nudge) | teach the gestures | WorldPicker.swift:75-87, 173-195 | none | skipped with Reduce Motion |
| Fullness step button (bottom left, three dots) | tap (`pressTap`) | steps to the next named fullness stop, wrapping | WorldPicker.swift:274, 129-145 | selection haptic | `stepFullness` returns if a drag is in progress |
| World dots (bottom centre) | VoiceOver `accessibilityAdjustableAction` | steps the world by 1 (increment or decrement) | WorldPicker.swift:298 | n/a | no touch action on the dots |
| "Tamam" (bottom right) | tap (`pressTap`) | closes the picker, the bot returns | WorldPicker.swift:249, HomeView.swift:303-316 | selection haptic | drawn only if `canConfirm`. `requiresSwipeBeforeConfirm` is false (WorldPicker.swift:16), so it is always drawn. |
| Rows, pops, resting bot while picking | tap | rows and cards still squash and haptic but `pop.open` is a no-op (`locked`). The resting bot is not drawn (tour.bot set). | PopHost.swift:49-52, HomeView.swift:270-271 | haptic only | see Dead or doubtful |
| Strip box pan | off | | StripView.swift:279 | | `enabled: !picking` |

## 8. Developer page and other Debug-only touches

See list 3.

## LIST 1. Inconsistencies

1. Settings has three routes: bot long press 0.5 s (home), gear control in the stage wait phase, and VoiceOver action "Ayarlar". The only affordance on the home is a note inside Settings ("hold the bot"). The picker has one route in: Settings, row "Ortam".
2. Closing differs by surface. Pop: tap on the scrim. Overview and past: tap on the scrim or outside the card, plus VoiceOver `.escape` (the pop has no `.escape`). Stage, Settings and picker: no outside tap. Stage closes by bot tap, Settings by "Bitti", picker by "Tamam".
3. The stage bot tap means different things by phase: cancel, finish, nothing, dismiss. The mic tap in the same phase does finish, stop-and-stay, resume or restart. "Finish" is reachable by bot tap, mic tap, or Return (typing).
4. Two tap implementations: `pressTap` (touch-down squash plus selection haptic) versus `Button` + `PressStyle` (squash only, no touch-down haptic) for menu parts and the menu head, versus a plain `Button` for "Geri al" (no squash, no haptic) versus `onTapGesture` for day bar cells (no squash, no haptic) versus `ShareLink` plain (no feedback). "Day line" uses `pressTap(scale: 1)`: haptic without squash.
5. Haptic at touch-down for presses, but outcome contacts (tick, drop, whole, selection) only for pop menu choices. Stage ask choices (`tap` closures) and "Geri al" have no contact. The pop menu's outcome and the stage menu's closures both use `MenuView`.
6. Same action by different gestures: toggling a stack is a tap on its title (home, past). The work toggles with a tap on its backing. The day line toggles with a tap. Opening the overview: tap on the strip label or tap on the end card. Past-line tap opens the past, while its stacks' pieces do nothing.
7. The same component (`GroupView`) opens things from a piece on the home but not in the past (no `onPiece`).
8. The day bar: a tap does not give the selection haptic that a scrub gives for each crossed day.
9. Hold durations: bot 0.5 s (no feedback at the mark), erase 1.5 s (visual fill, no haptic), debug mark 0.6 s.
10. World picker vertical drag sets fullness, but the same fullness is also reached by the step button. World change by sideways swipe, or by VoiceOver adjust on the dots only.
11. Two forms of "drag" competing for sideways pans: strip box (`HorizontalPan`) and the picker (`DragGesture(10)`). The picker handles this by turning the strip pan off, but not the bar scrub.
12. Return key: only the stage field uses it. The Settings name field and key field have no `onSubmit`.

## LIST 2. Dead or doubtful

Looks tappable but no action:
- Overview deadline rows (OverviewView.swift:73-86). They are plates with a mark, title and hour.
- Past: pieces in an open day stack squash and give the haptic but do nothing (PastView.swift:56, GroupView.swift:249).
- Notification examples' answer chips (SettingsView.swift:397-403), drawn in the clay `ctl` plate like buttons.
- `RowView` has its own `pressed` state and scale (Home/Row.swift:31, 84-85). I found nothing that sets it, so that squash is never triggered (the squash comes from `PressTap`).
- The stage bot in the think phase: tap squashes and gives the haptic, action is `break`.
- Bot's line text: touching it only hushes it. No tap action (only "Geri al" has one).
- Rows and cards during the picker: they still squash and haptic, but the pop is locked.
- Menu is empty for a non-`.thing` source (Home.swift:242), so the pop opens with a sentence and no choices.

Action with no visible affordance:
- Long press on the resting bot opens Settings (the only hint is a note inside Settings).
- The sideways and vertical picker gestures (taught by automatic nudges, no words), and the day bar scrub (code comment says discoverability was an issue, so there is no hold).
- Any touch on the home hushes the bot's line (after 0.4 s) and cuts a running tour.
- A tap on the day bar cell picks a day (no affordance beyond the labels).
- "Settings" gear exists only in the stage wait phase.
- Hold-to-erase has its sentence as the only affordance.

Competing gestures on the same area:
- `pressTap` on the bot: a tap and a 0.5 s long press on one view. A slow tap held over 0.5 s opens Settings instead of the stage. The code does not state which wins if a touch ends exactly around 0.5 s. Both are plain modifiers on the same view (tap first, long press second).
- Strip box: `HorizontalPan` on the box and another on the day bar are both active at the same time (always simultaneous). `drag` ignores changes while `barPan` is true, but `barPan` is set only on the bar's first `changed`. If the box pan's first `changed` runs first, it holds the driver (StripView.swift:264-270) before the bar claims it.
- Strip card `pressTap` (tap and 8 pt slop) under the strip pan, with the scroll as well (all three are simultaneous).
- Three full-screen simultaneous `DragGesture(minimumDistance: 0)` on the home (tour cut, line hush, line hold) plus `SpatialTapGesture` on the root, and the picker's `DragGesture(10)`, all alongside the scroll and the `pressTap` recognisers.
- Day bar: `onTapGesture` on each day inside a `HorizontalPan` on the same bar.
- Settings page scroll with `ClaySlider` (DEBUG): a `DragGesture(minimumDistance: 0)` inside a vertical `ScrollView`, so vertical drags move the slider.
- Pop talk column and card: swallow taps with empty `onTapGesture {}`, so these areas take no scroll-through taps.
- The picker's sheets: opening the overview or the past (strip label, end card, past line) is not locked while `picking`, but the pop is.
- The day bar scrub is not disabled during the picker, while the strip drag is.
- Overview and past: tap-outside close is a background `onTapGesture` inside the scroll view; a scroll that ends as a tap could close it (not tested).

## LIST 3. Debug-only interactions

- BotLineView long press 0.6 s (`markHold`) on the bot's line: `DevLog.markLastWrong()`, then selection haptic and a bot nod (HomeView.swift:684-690, 707).
- Settings root row "Geliştirici" and the developer page (SettingsView.swift:102-104, 500-609). It holds:
  - Motor segment (Speech, Dikte, Yaz).
  - "Ses ışığı" `ClaySlider` 0 to 5, a drag with `minimumDistance: 0` (WorldPicker.swift:320, SettingsView.swift:611-621).
  - "Boş ev" segment A or B.
  - "Bot 30 Hz" switch.
  - Five sample-day rows plus "Örneği kaldır". Each loads or removes the sample and closes Settings.
  - "Galeri ve Referans" opens a `fullScreenCover` (`GalleryIndex`) with an xmark `Button` (:557-562). The Gallery uses `NavigationLink` rows (Debug/Gallery.swift:112, 117). `ReferenceView` has a `Toggle` and a `Slider` (Debug/ReferenceView.swift:30-31) and two-axis scroll.
  - "Geliştirici kaydı" switch (`DevLog.enabled`).
  - "Tanılamayı yenile" row.
  - Selectable diagnostics text (`textSelection`).
- Release builds draw `EmptyView` for `.developer` (:79). The page is unreachable there.
- Launch arguments: `-open settings[.page]` or `picker` (HomeView.swift:244-250, SettingsView.swift:40-43), `-tourProbe`, `-waitPhase`, `-autoSay`, `-pickerSweep`, `-pickerMeter`, `-probeRun`, `-popSkip`, `-popCopy`, `-popBotLive`, `-speechTest` (OffloadApp.swift, AppModel.swift:236-262, PopHost.swift:277-290, HomeWithPop.swift:183-191).
- `DevLog` events on every tap (`SpatialTapGesture`, HomeView.swift:207-217, `logHit`) and pop open (PopHost.swift:55-58), `T80Probe`.
- `Row.swift` accessibility value `w=...` (DEBUG, :88-92). Not a gesture.
- UI test identifiers (strip.label, strip.bar, strip.card, row.plate, overview.card, pop.talk, bot.line, stage.bot, stage.settings, picker.done, picker.step, picker.name, settings.back, settings.done, settings.ortam, sample.*) are present in release too (not under `#if DEBUG`), except `tour.probe` and the row width value.
- `AppModel.engine` (typed, speech) is chosen on the developer page. Because `beginListening(voice:)` ignores voice when the engine is `.typed` (AppModel.swift:371), a stored `.typed` engine changes what the resting bot tap does. I did not check what the Release default is.

Not checked: the `OffloadUITests` interaction scripts, and the exact SwiftUI precedence when `onTapGesture` and `onLongPressGesture` share a view.
