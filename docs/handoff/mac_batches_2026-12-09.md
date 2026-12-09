# Work order for the Mac session: six installs, 2026-12-09

Written by a lead's agent on 2026-12-09 from `docs/ROUTE.md` (workstreams A6, B3, B5, B6, B7, D3, D4, E3, F4),
`docs/research/interaction_map_2026-12-06.md`, `docs/research/integration_seams_2026-12-06.md`,
`docs/research/walk_review_2026-12-06.md`, `docs/SCREENS.md` C, `docs/decision_log.md` §66, §69, §73, §75 and
`docs/research/open_items_2026-12-09.md` tables 1, 4, 6, 8, 10, checked against the code at 50ee6ab. Line numbers
are from that commit. You have not seen today's conversation; this file is meant to be enough. Do not ask Eren
anything about it: where the code differs from what is written here, take the choice closest to the five rules below,
write it in `ios/NEXT.md`, and tell the lead.

## Before you start

- **What is on the phone:** 752e949 (built on 2f45eb8's app code). Not on the phone yet: a5fb820 (stage help, W1,
  W2, W5, W6) and the kit and core work of §71, §72 and prompt agent-2026-12-06.3.
- **The signing profile ended 2026-12-06 23:55 TR.** The app most likely does not open on his phone. Batch 0 fixes
  that with a fresh build and nothing else.
- Standing rules from `ios/NEXT.md` hold: install only after five quiet minutes, `NO_LAUNCH=1`, his standing yes for
  installs (§70), never drive his phone, the Mac is shared (`xcode_slot.sh`, own simulator 4EB3200C only).
- **One batch is one install.** Each batch: build, run the UI suite on your own simulator, commit (trailers as
  usual), install, send him the batch's numbered "what you will see" list in Turkish as written below, update
  `ios/NEXT.md`, report the commit and stamp to the lead. Do not merge two batches into one install, and do not
  install a batch without its list.
- **No kit or core change is needed for any item below.** If one turns out to be needed, stop that item and tell the
  lead; ship the rest of the batch.
- None of these items is a fault he has raised twice. If he reports one of them again after its install, its fix
  ships alone in the next install.

## The rules every item serves (interaction map, decided in §73 and §75)

1. A tap on a thing opens it. A tap on a container's title opens or closes the container.
2. A tap outside an opened thing or sheet closes it. Full surfaces (stage, settings, picker) close by their own one
   control.
3. A hold exists in exactly two places: the resting bot (settings) and "Bütün verileri sil". Nothing else hides
   behind a hold.
4. Whatever answers a touch gives the same press: the squash and the touch-down haptic. Whatever does nothing gives
   neither.
5. An outcome (done, dropped, whole) has its contact sound and haptic wherever it is chosen.

## Choices this order makes (the lead records them in the decision log; you build them)

- **Empty home: layout B "Başlığın yerinde" stays, A "Bant" is deleted.** Reasons: his newest word (T90, "Sanırsam B
  olabilir"), B is the default on his phone since 972375d and drew no complaint, and the inventory (H8) proposed B.
  §66's text says "lower left"; B puts the clock in the header's slot. The lead notes the change.
- **"Bütün verileri sil" also resets the app's settings,** so the sentence on the page becomes true (§69 "leaves
  nothing"; §73 "the first run plays again after delete everything").
- **The held-words count is shown in Settings › Verin** until the lead designs the "held" mark (B7, A3). §69 asks
  for it outside the developer page; this is the smallest true place.
- **Rule 5 on the stage:** a placing that closes, drops or completes a work plays that outcome's contact (tick, drop,
  whole) instead of the plain land contact, whether he said it or tapped "Evet".
- **A tap on an overview row opens that thing** (§73): the sheet closes and the thing's pop opens.

---

## Batch 0: back on the phone (nothing to build)

Purpose: the app opens again on his phone, and the work already built since 752e949 reaches him.

| # | What | Smallest step | Verified by |
|---|---|---|---|
| 0.1 | The profile ended; the app does not open | build head as it is and install (`ios/scripts/install_phone.sh`, `NO_LAUNCH=1`) | the install log; his next opening |
| 0.2 | a5fb820 and the kit since 752e949 are not on the phone | same install | the stamp in Geliştirici › Tanılama shows the new commit |

What he will see (send this list with the install):
1. Uygulama yine açılıyor.
2. "Anahtar yok", "anahtar kabul edilmedi" ve "harcama sınırı" satırlarında artık "Anahtarı aç" var; anahtar sayfasını açar.
3. Mikrofon ya da konuşma tanıma kapalıysa, satırdaki "Telefonun ayarlarından" sözüne dokununca telefonun ayarları açılır.
4. Konuşma ekranındaki küçük açıklama satırları artık botun satırı kadar büyük ve okunaklı.
5. Yazarken klavyenin tuşu artık mavi değil.
6. "Yarın 11'de" sabah 11'e yerleşir; "13'ten 15'e kadar" 13'te başlar ve iki saat sürer.

Must not change: anything. No code change in this batch.

---

## Batch 1: settings with no dead row (B3, D4 part, E3 part)

Purpose: every row in Settings does what it says, and a "Hakkında" page says plainly what leaves the phone.

| # | Today (file:line) | Must do instead | Smallest fix | Verified by |
|---|---|---|---|---|
| 1.1 | Root shows "Bildiklerim" with an empty page (`Views/SettingsView.swift:101`); memory is later work (ROUTE G) | not shown | remove the row; leave `KnowsPage` in code for when memory returns | UI test: root has no "Bildiklerim" |
| 1.2 | Root shows "Bildirimler" with a switch nothing reads and two example cards whose chips look like buttons (`:102`, `NotifyPage` `:208-224`, `SetExample` `:387-412`; faults W7, I9) | not shown until the reminders batch (B2, §74) replaces the page | remove the row; leave `NotifyPage` in code, the reminders brief rewrites it | UI test: root has no "Bildirimler" |
| 1.3 | No "Hakkında" | a page "Hakkında" as the last row before Geliştirici, value = the short version ("1.0") | `SetPage.about`, an `AboutPage` in the same parts (`SetGroup`, `SetLine`, `SetNote`, no new part); `-open settings.about` hook; content below | UI test opens it; screenshot tr and en |
| 1.4 | The held-words count is shown only on the Debug page (`:521-522`) | Verin shows it when words wait, and nothing when none wait | a `SetNote` on `DataPage` from `model.session.queue.waiting.count`, new key `settings.data.held` | UI test with the canned transport failing (`-cannedFail offline`): the note appears; screenshot |
| 1.5 | The erase sentence promises "bildiklerim ve bu ayarlar" (`settings.data.erase.sentence`) but erase leaves UserDefaults (world, bot name, speech language, sounds, haptics; `AppModel.swift:543-570`) | erase removes the app's settings too; the sentence names what goes | in `.erase`: `UserDefaults.standard.removePersistentDomain(forName: Bundle.main.bundleIdentifier!)`, then `adoptWorld(.stone)` and `fullness = 0` (no fade); new sentence below | extend `DataPathsUITests`: change the speech language and the bot name, erase, relaunch: both are back to default |
| 1.6 | The name field and the key field ignore Return; "Sına" can be tapped again while checking (`:156`, `:182`, `:193-195`, `AppModel.swift:661`; fault I8) | Return ends the name edit; Return on the key field saves it as "Kaydet" does; a second "Sına" while checking does nothing | `.submitLabel(.done)` on both; `.onSubmit` on the key field runs the save; `guard !isChecking` at the top of `checkKey()` | UI test: type a key and Return, the row says "Kayıtlı" |
| 1.7 | The export file is written every time Verin is drawn (`:267`, `model.exportFile()` in the body), so a full copy sits in tmp after he only looked | the file is written when he taps "Dışa aktar", named with the day | a `Transferable` with a `FileRepresentation` that writes on demand, file name `Offload-<yyyy-MM-dd>.json` (ISO date, not localized); the erase still removes it | UI test: Verin opened and closed without export leaves no file (a Debug accessibility value or devlog event says whether the file exists) |

New and changed strings (bot's voice, Turkish first):

| Key | Turkish | English |
|---|---|---|
| `settings.about` | Hakkında | About |
| `settings.data.held` (plural in en) | Söylediğin %@ şey bekliyor; yapabildiğimde yerleştiririm. | one: One thing you said is waiting; I'll place it as soon as I can. other: %@ things you said are waiting; I'll place them as soon as I can. |
| `settings.data.erase.sentence` (changed) | Bu telefondaki her şey silinir: şeyler, günler, anahtar ve bu ayarlar. Geri getiremem. Uygulama ilk günkü gibi açılır. | Everything on this phone is deleted: things, days, the key and these settings. I cannot bring it back. The app opens as on the first day. |

### The "Hakkında" page, full content

Layout: the page title, one group with the version rows, then each topic as a short heading in the row title type
followed by its notes. The build row shows only when `OffloadCommit` is stamped. The feedback block shows only when
the feedback address constant is set (it is not set today, so the block is not on his phone); keep the address in one
constant, `About.feedbackAddress`, empty for now. The developer-log note shows only in Debug builds and only while
`DevLog.enabled` is on.

| Key | Turkish | English |
|---|---|---|
| `settings.about.version` (row) | Sürüm | Version |
| (row value) | `<CFBundleShortVersionString> (<CFBundleVersion>)`, today "1.0 (1)" | same |
| `settings.about.build` (row, stamped builds only) | Yapı | Build |
| (row value) | `<OffloadCommit> · <OffloadBuilt>` | same |
| `settings.about.leaves.title` | Telefondan ne çıkar | What leaves the phone |
| `settings.about.voice` | Sesin: Söylediğini bu telefonda, Apple'ın cihaz üstü konuşma tanımasıyla yazıya çeviririm. Ses telefondan çıkmaz. Konuştuğun dilin tanıma modeli telefonda yoksa Apple'dan bir kez indirilir; telefonda cihaz üstü tanıma yoksa yazmanı isterim. | Your voice: I turn what you say into text on this phone, with Apple's on-device speech recognition. The audio does not leave the phone. If the recognition model for your language is not on the phone yet, it is downloaded once from Apple; if the phone has no on-device recognition, I ask you to type. |
| `settings.about.words` | Söylediklerin: Anlamak için söylediğin ya da yazdığın cümleyi, bu konuşmada az önce söylediklerini ve listendeki şeylerin bir özetini (adları, günleri, saatleri) Anthropic'in Claude API'sine gönderirim. Senin anahtarınla gider; gelen cevapla şeyleri yerleştiririm. | What you say: to understand it, I send the sentence you said or typed, what you said earlier in this talk, and a summary of the things on your list (their names, days and times) to Anthropic's Claude API. It goes with your own key; with the answer, I place things. |
| `settings.about.terms` | Anthropic'in bunları ne kadar tuttuğu kendi API koşullarında yazar. | How long Anthropic keeps them is set out in its API terms. |
| `settings.about.keyCheck` | Anahtarını sınadığında yalnızca anahtarın geçerli mi diye sorarım; içinde senin bir sözün olmaz. | When you test your key, I only ask whether it is valid; nothing you said goes with it. |
| `settings.about.nothingElse` | Başka hiçbir şey çıkmaz: reklam yok, analiz yok, izleme yok. | Nothing else leaves: no ads, no analytics, no tracking. |
| `settings.about.where.title` | Verin nerede | Where your data is |
| `settings.about.where` | Şeylerin, günlerin ve ayarların yalnızca bu telefonda, uygulamanın kendi alanında durur; telefon kilitliyken dosyan şifreli kalır. Telefonunun yedeği (iCloud ya da bilgisayar) açıksa, başka uygulamaların verisi gibi bu da yedeğe girer. | Your things, days and settings stay only on this phone, in the app's own space; while the phone is locked, your file stays encrypted. If your phone's backup (iCloud or a computer) is on, it is included like other apps' data. |
| `settings.about.key` | Anahtarın Anahtar Zinciri'nde, yalnızca bu telefonda durur; yedeğe ve başka cihazlara geçmez. | Your key is kept in the Keychain on this phone only; it does not go into backups or to other devices. |
| `settings.about.delete.title` | Nasıl silinir | How to delete it |
| `settings.about.delete` | Ayarlar › Verin › Bütün verileri sil: basılı tutunca her şey silinir, anahtar da. Uygulamayı telefondan silmek de verilerini siler. Önce bir kopyasını saklamak istersen: Ayarlar › Verin › Dışa aktar. | Settings › Your data › Delete all data: hold, and everything is deleted, the key too. Deleting the app from the phone also deletes your data. To keep a copy first: Settings › Your data › Export. |
| `settings.about.devlog` (Debug only, log on) | Bu geliştirici yapısında, geliştirici kaydı açıkken isteklerin ve cevapların bir kaydı da tutulur, yalnızca bu telefonda. Bütün verileri sil onu da siler. | In this developer build, while the developer log is on, a log of requests and answers is also kept, on this phone only. Delete all data removes it too. |
| `settings.about.feedback.title` | Geri bildirim | Feedback |
| `settings.about.feedback` | Bir şey ters gittiyse ya da bir fikrin varsa, uygulamayı yapana yaz: %@ | If something went wrong or you have an idea, write to the person who makes the app: %@ |
| (the address) | `<feedback address, to be set>` | same |

What each sentence rests on, and what could not be verified in code:
- Voice on the device: `Platform/AppleSpeechEngine.swift` uses only `SpeechAnalyzer` with `SpeechTranscriber` or
  `DictationTranscriber` and downloads their assets through `AssetInventory`; when neither has the language it throws
  `.turkishUnsupported` and the stage offers typing. That these modules never send audio is from Apple's
  documentation, **not checked with a network capture**.
- What goes to Anthropic: `OffloadKit/Agent.swift` (base URL `https://api.anthropic.com`, the key in `x-api-key`),
  `AgentView.render` (today, the coming 14 days, deadlines, works, up to 15 waiting things, closed today: titles, days,
  times), and the talk's conversation. The bot's name and the "how much it talks" setting are not sent (nothing reads
  them). "Sına" is `GET /v1/models/<model>` with no content. Anthropic's retention is **not in the code**; the sentence
  points to its terms.
- Nothing else leaves: one base URL in the app and kit, no analytics or crash SDK (grep of `ios/`). **Not checked
  with a network capture.** Apple's own system services (the speech model download, crash reports he may share with
  Apple in the phone's settings) are outside the app.
- Where: the snapshot is in Application Support with `.completeFileProtection` (`OffloadKit/Persistence.swift:16, 59`);
  nothing sets `isExcludedFromBackup`, so phone backups include it. **Restoring from a backup was not tested.**
- Key: `Platform/Keychain.swift:33-34`, `kSecAttrAccessibleWhenUnlockedThisDeviceOnly`, not synchronizable.
- Delete: true once 1.5 lands (settings included). Deleting the app removes its container (iOS behaviour).

What he will see (send this list with the install):
1. Ayarlar'da artık "Bildiklerim" ve "Bildirimler" yok; ikisi de içi dolunca geri gelecek.
2. Ayarlar'ın sonunda yeni bir "Hakkında" sayfası var: sürüm, telefondan neyin çıktığı, verinin nerede durduğu, nasıl silindiği.
3. Bekleyen sözler varsa "Verin" sayfası kaç tane olduğunu söylüyor.
4. "Bütün verileri sil" artık ayarları da siliyor ve cümlesi bunu söylüyor.
5. Ad ve anahtar alanlarında klavyenin tuşu düzenlemeyi bitiriyor; anahtar alanında tuş anahtarı kaydediyor.
6. "Dışa aktar" dosyası adında günün tarihiyle geliyor.

Must not change: the settings structure and its parts (§60, §65; no Sade look yet, that is C4); the key page and the
"Anahtarı aç" route from the stage; the 1.5 s hold on erase and its fill; the long press on the bot as the quiet way
in; the Geliştirici page in Debug.

---

## Batch 2: the home and its sheets (A6 rules 1 and 2, B5)

Purpose: what looks like a thing opens it, what does nothing does not pretend, and the empty home has one face.

| # | Today (file:line) | Must do instead | Smallest fix | Verified by |
|---|---|---|---|---|
| 2.1 | Overview rows look like rows and do nothing (`Home/OverviewView.swift:73-86`; decided in §73) | a tap on a row closes the sheet and opens that thing's pop; the row gives the common press | `OverviewView` gets `onOpen: (String) -> Void`, rows get `.pressTap`; `HomeWithPop.swift:129` passes a closure that calls `closeSheet()` and then `pop.open(source: "dl:" + id, thing: id)`. The pop must not grow from the screen's corner: if the strip card's frame is not known (`pop.sources["dl:" + id]` nil), slide the strip to that card first, or open from the row's own frame; your choice, record which | extend `OverviewUITests`: tap a row, `pop.talk` appears with that title |
| 2.2 | Two empty-home layouts and a Debug switch (`Home/HomeScreen.swift:304-358`, `ClockPage.layoutKey`; `Views/SettingsView.swift:518, 629-634`) | only B, "Başlığın yerinde" | delete `band(_:)`, the `@AppStorage` layout and `layoutKey`, `EmptyLayoutRow` and its row, `NativeChoices.EmptyHome.lineAboveBand` if nothing else uses it; update the doc comment | screenshot of the blank sample (`sample.blank`) tr and en |
| 2.3 | Pieces in an open day of the past squash and tick, then nothing happens (`Home/GroupView.swift:249`; `Home/PastView.swift:56` passes no `onPiece`; fault I1) | no press there (rule 4) | make `onPiece` optional in `GroupView` and `GroupPieces`; attach `.pressTap` only when it is set | screenshot plus a UI test tap that opens no pop |
| 2.4 | While the world picker is open, rows and cards still squash and tick (the pop is locked, `Pop/PopHost.swift:49-52`), the strip label, "Hepsi" and the past line still open their sheets, and the day bar still scrubs (`Home/StripView.swift:206`; fault I2) | while picking, nothing on the home answers a tap, and no sheet opens | `PressTap` gains `enabled: Bool = true` and reads `@Environment(\.picking)`; when picking or not enabled: no squash, no haptic, no action. The picker's own bar is outside that environment (`Views/HomeView.swift:129-131`) and keeps working. Pass `enabled: !picking` to the bar's `HorizontalPan` and guard the day-cell tap (`StripView.swift:199`) | extend `PickerSweepUITests`: with the picker open, tap a row and the strip label: no pop, no sheet; "Tamam" still closes |
| 2.5 | The pop cannot be closed by VoiceOver's escape; the sheets can (`Pop/PopHost.swift:144-151`; fault I6) | escape closes the pop | `.accessibilityAction(.escape) { pop.close() }` on the pop layer | VoiceOver two-finger scrub on the simulator, or a UI test calling the escape action |

No new strings. (2.1: the rows get the accessibility trait `.isButton` and the label "<title>, <hour>".)

What he will see (send this list with the install):
1. "Teslimler" listesinde bir satıra dokununca liste kapanıp o şey açılıyor.
2. Boş ev artık tek: saat, başlığın yerinde (B). Geliştirici'deki "Boş ev" seçimi kalktı.
3. Önceki günlerde, açık bir günün parçalarına dokununca artık sahte bir tık yok.
4. Ortam seçerken evdeki satırlar, kartlar ve "Teslimler" artık tepki vermiyor; yalnızca kaydırma ve "Tamam" çalışıyor.

Must not change: the pop's open and close motion and springs; the sheet's motion; a tap on the scrim still closes a pop
or a sheet; the clock page B's geometry; the strip's own drag outside the picker.

---

## Batch 3: talk survives interruptions (B6, app side, plus one stage fault)

Purpose: nothing he is in the middle of saying is sent half-done or lost, and the day turns over while the app is open.

What the code already does (bfd1028 and later, do not redo): the locked-file guard and reload, one timed retry of held
words, erase cancels the turn in flight and removes `tmp/Offload.json`, "Geri al" leaves after its window, a passed
time rolls into today (§69). What is left is below.

| # | Today (file:line) | Must do instead | Smallest fix | Verified by |
|---|---|---|---|---|
| 3.1 | Leaving the app while typing sends the half-typed sentence: `OffloadApp.swift:65` calls `finishIfListening` (`AppModel.swift:443`), which finishes the typed engine too (seam 7; decided in §69) | while typing, leaving keeps the draft on the stage and sends nothing; while the voice listens, leaving still finishes the utterance (unchanged) | `finishIfListening` returns at once when `typing` is true | UI test: start typing, press Home (`XCUIDevice.shared.press(.home)`), activate: the field still holds the words and nothing was placed |
| 3.2 | A phone call (or Siri, an alarm) while the mic listens: no `AVAudioSession` interruption observer; the silence timer sends the half sentence (seam §6) | on an interruption the mic stops, the words stay on the stage in the field, unsent, with a calm note | `AppModel` observes `AVAudioSession.interruptionNotification`; on `.began` while a voice engine runs and the phase is listening: set `interrupted = true`, call `switchToTyping()` (it keeps the words and cancels the listen task before the engine's final arrives). The stage note shows `speech.interrupted` until he types or taps the mic. 3.1 must land with it: a full-screen call also sends the app to the background | Debug hook `-interruptAfter <s>` posts a synthetic `.began`; UI test with `-autoSay`: after the hook the field holds the words and nothing was placed |
| 3.3 | Open across midnight: the clock re-reads (`Views/HomeView.swift:61`) but works are re-planned and offers run only on `.appeared` (seam §5) | the day turns over properly while the app stays open | observe `UIApplication.significantTimeChangeNotification` in `AppModel.init` and `send(.appeared)` (what a return to the front already does) | Debug hook `-postDayChangeAfter <s>`; devlog event `day-changed`; UI test that the hook triggers one `.appeared` |
| 3.4 | Two tours can run at once: a pop move during the first tour's fly-home starts a second; the first's completion clears `tour.bot` mid-flight (`Views/HomeView.swift:118, 197, 361, 494`; seam §2) | one tour at a time: a new tour cuts the running one and waits for it to end | one helper used at the three starts: if `tour.active`, `tour.cut += 1` and `await Self.until { !tour.active }`, then start | a TourCutUITests-style test (tour running, a move chosen in a pop during the fly-home, the resting bot present at the end); if the race cannot be staged, say so and the lead reads the diff |
| 3.5 | The stage's past rows still wear the before-landing ring (`Stage/StageLook.swift:316` uses `heardRow`, which draws the ring at `:453`; D70 #19, H7) | an earlier exchange's rows show the filled mark: they have landed | `heardRow` takes `landed: Bool`; past rows pass true and draw `MarkView(area:state: .open)` in the ring's column | screenshot of the wait phase with past rows (`-waitPhase`) |

New strings:

| Key | Turkish | English |
|---|---|---|
| `speech.interrupted` | Araya bir şey girdi. Söylediğin burada duruyor; yazarak ya da mikrofonla sürdürebilirsin. | Something cut in. What you said is still here; go on by typing or with the mic. |

What he will see (send this list with the install):
1. Yazarken uygulamadan çıkıp dönünce yazdığın yerinde duruyor; yarım cümle gönderilmiyor.
2. Konuşurken bir arama ya da alarm araya girerse söylediğin gönderilmiyor, yazı alanında bekliyor.
3. Uygulama gece yarısı açık kalırsa yeni gün kendiliğinden düzenleniyor.
4. Bot bir şeyi taşırken başka bir şey taşırsan artık yolda kaybolmuyor.
5. Konuşma ekranında önceki konuşmanın satırları artık dolu işaretle görünüyor, halkayla değil.

Must not change: leaving while the voice listens still finishes the utterance ("nothing said is lost"); the silence
windows (1.8 s and 3 s); the tour's visits, order and timing; the stage layout.

---

## Batch 4: one press, one contact (A6 rules 4 and 5)

Purpose: every control that answers a touch feels the same, and every outcome sounds the same wherever it happens.

| # | Today (file:line) | Must do instead | Smallest fix | Verified by |
|---|---|---|---|---|
| 4.1 | "Geri al" is a plain `Button` (`Views/HomeView.swift:673`), a day cell is `onTapGesture` (`Home/StripView.swift:199`), "Dışa aktar" is a plain `ShareLink` (`Views/SettingsView.swift:267`), the erase piece has no touch-down haptic (`HoldToErase`, `:483-500`); fault I4, S15 | the common press on each | "Geri al": a `Text` with `.pressTap`; a day cell with a deadline: `.pressTap(scale: 1)`, a day cell without one: no press; the export row: a `ButtonStyle` that squashes and plays `.selection` on press; the erase piece: `.selection` when `held` turns true | screenshot mid-press where it can be caught; the rest by reading the diff |
| 4.2 | The strip label presses when the strip is empty and does nothing (`Home/StripView.swift:70`) | no press when there is nothing to open | `.pressTap(enabled: !items.isEmpty)` (from 2.4) | screenshot |
| 4.3 | Pop menu parts and stage choices squash but give no touch-down haptic (`PressStyle`, `Pop/PopHost.swift:455-460`) | the same haptic as every other press | play `.selection` when `configuration.isPressed` turns true. Check on the simulator log that the outcome's tick still sounds after it (`minRepeat` applies to sounds only; `.selection` has none) | the existing pop UI tests; a Feedback log line in Debug |
| 4.4 | The stage bot in the thinking phase squashes and ticks, and does nothing (`Stage/StageLook.swift:207`, `Views/StageView.swift:197`; fault I3) | no press in that phase | pass `enabled: false` to its `pressTap` while the phase is think | screenshot of the think phase pressed |
| 4.5 | The hold on the resting bot gives nothing at the moment settings opens (`Theme/Press.swift:24`; fault I7) | one selection haptic at the mark | in `perform:`, `Feedback.shared.play(.selection)` before `hold?()` | reading the diff; his hand |
| 4.6 | An outcome reached on the stage (he says "bitti", or taps "Evet" on a draft that closes or drops) plays only the plain land contact (`Views/HomeView.swift:190`; fault I5) | the pop's contact for that outcome: tick for a closed thing or part, drop for a dropped one, whole for a closed work; land otherwise | at `:190`, pick the contact from `model.session.lastChanges?.rows`: any `.closed` row (whole if that thing has a `work`), else any `.dropped`, else `.land`; one contact per placing | a UI test with `-cannedAI` closing a thing, the Feedback log line says tick |
| 4.7 | `RowView` keeps a `pressed` state nothing sets (`Home/Row.swift:31, 84-85`; fault I10) | gone | delete the state and its two modifiers | build; `RowWidthUITests` |

No new strings.

What he will see (send this list with the install):
1. "Geri al", gün şeridindeki günler, "Dışa aktar" ve silme parçası artık her dokunulan şey gibi hafifçe basılıyor ve titriyor.
2. Bir şeyin menüsündeki seçenekler ve konuşma ekranındaki seçenekler de dokunur dokunmaz aynı küçük titreşimi veriyor.
3. Bot düşünürken ona dokunmak artık sahte bir tepki vermiyor.
4. Bota basılı tutunca ayarlar açıldığı anda küçük bir titreşim var.
5. "Bitti" ya da "bıraktım" deyince, ya da bir öneriye "Evet" deyince, menüden seçmişsin gibi aynı ses ve titreşim geliyor.

Must not change: `Tokens.Press.scale`, the press spring, the sounds themselves, `minRepeat`, the night volume; the
mic-listening mute of every haptic and sound; the 0.5 s bot hold and the 1.5 s erase hold.

---

## Batch 5: access and language (D3, D4)

Purpose: the main controls speak their names, the app respects Reduce Transparency, and dates follow the app's language.

Step one, before building: walk the app with VoiceOver, Reduce Motion, Reduce Transparency and the largest text size
on your own simulator and write the list to `ios/reports/access_audit_2026-12.md` (each finding: where, what, how bad).
Build only the rows below in this batch; send the rest of the list to the lead, who decides the next.

| # | Today (file:line) | Must do instead | Smallest fix | Verified by |
|---|---|---|---|---|
| 5.1 | The stage bot is always called "Tamam" (`Stage/StageLook.swift:208`), though it closes, cancels or sends by phase (`Views/StageView.swift:190-199`) | its name says what it does: listen with nothing heard, wait, ask, heard: "Kapat"; speak: "Tamam"; typing with words: "Gönder", without: "Kapat"; think: hidden from VoiceOver | `StageModel` carries `botLabel`, set in `StageView.look` | UI test reads the label in three phases |
| 5.2 | Nothing reads Reduce Transparency; the stage, settings, pop and sheets blur the home (`Views/HomeView.swift:163`, `Pop/HomeWithPop.swift:112, 172-178`) | with Reduce Transparency on: no blurred copy; the world's veil ground (`Tokens.Surfaces.stageVeil.ground`) drawn opaque behind those surfaces | `@Environment(\.accessibilityReduceTransparency)` at those four places | screenshots with the setting on and off |
| 5.3 | Dates and numbers use `Locale.current` (`Words.swift:9-12, 34`; `Home/HomeData.swift:212`; `Home/OverviewView.swift:25, 39`): an English app on a German phone shows German dates (seam §7) | they follow the app's language | one `Words.locale = Locale(identifier: Bundle.main.preferredLocalizations.first ?? "tr")`, used at those places | UI test launched with `-AppleLanguages (en) -AppleLocale de_DE`: the header's date is English |
| 5.4 | Ses ve dil does not say which language the app and the bot use | one note says it | new `SetNote` under the language choice (`Views/SettingsView.swift`, `SoundPage`) | screenshot tr and en |

New strings:

| Key | Turkish | English |
|---|---|---|
| `stage.send` | Gönder | Send |
| `settings.sound.appLanguage` | Uygulama ve botun cevapları telefonunun dilini izler (Türkçe ya da İngilizce). Burada konuştuğun dili seçersin. | The app and the bot's replies follow your phone's language (Turkish or English). Here you choose the language you speak. |

(5.4 rests on `AppModel.swift:168-169`: the agent's language is the app's localization. What the app shows on a phone
set to a third language is **not verified**: the development region is `tr`.)

What he will see (send this list with the install):
1. "Ses ve dil" sayfası artık uygulamanın ve botun hangi dilde konuştuğunu söylüyor.
2. VoiceOver açıkken konuşma ekranındaki bot ne yapacağını söylüyor: "Kapat", "Tamam" ya da "Gönder".
3. Telefonda "Saydamlığı Azalt" açıksa, arkadaki bulanık ev yerine düz bir zemin var.
4. Telefonun bölgesi başka bir ülke olsa da tarihler uygulamanın dilinde yazıyor.

Must not change: anything with those settings off; the Turkish strings already on the phone; Reduce Motion's
existing behaviour (it is audited, not changed, in this batch).

---

## Work without an install (E3, F4)

These change nothing he can see; they run on your simulator and are reported to the lead. Do not install for them.

| # | What | How | Done when |
|---|---|---|---|
| W1 | His data survives an update | a script that installs the build now on the phone, adds a thing with the canned transport, installs head over it, launches: the thing is there | the script is in `ios/scripts/` and passes |
| W2 | Erase with a turn in flight leaves nothing (§69) | `DataPathsUITests`: a slow canned answer (add a Debug delay argument if none exists), erase during it, relaunch: no thing comes back | the test passes |
| W3 | An unreadable file is kept aside and the app starts | Debug hook writes junk into the snapshot before launch; the app starts empty and an aside file exists | the test passes (how he is told is not built: see "Not ready") |
| W4 | A Release build is clean | build Release through `xcode_slot.sh`; list every warning; run `SettingsUITests` in Release: no "Geliştirici" row, `-open settings.developer` shows nothing | warnings at zero or each one listed with its reason |

---

## Not ready to build: needs a design from the lead first

- **The "held" mark and what he sees while words wait offline (B7, A3, seam 9).** Batch 1's count in Verin is the
  interim. Needs: where the mark sits, when it leaves, what the line says when the words land.
- **Timed entries on the day line do nothing ("19:00 Coffs", T112 #2, H18).** Rule 1 says a tap opens them, but the
  open day line is a morph of pieces, and a fixed entry's pop (what it offers, where it grows from) is not drawn.
  Reminders (B2) give them their function; design the entry's pop with that brief.
- **An off-stage question or proposal while a pop, a sheet or the picker is open (seam §1).** Today the stage opens
  over the pop. Needs the rule: wait until the surface closes, or show it on the bot's line.
- **How he is told about a write that failed (full disk) or an older file kept aside (seams §4 and 6, G7).** Belongs
  to the failure states as one set (G1).
- **Text size (D3).** The text roles are fixed sizes in a designed layout; which surfaces grow and which wrap needs a
  design pass. The audit in Batch 5 lists where it breaks.
- **Launch screen matching the first frame (F4).** The generated launch screen is the system background; the first
  frame is the world's ground. Wait for Sade's tokens (C3), since Sade becomes the default world and follows light
  and dark.
- **The bundle id is `com.example.offload`, version 1.0 (1).** A real id needs his developer membership (ROUTE "For
  Eren" 2).
- **The first run playing again after erase (§73).** Batch 1 makes the erase complete; the replay comes with the
  first-run brief (D1).
- Observe, do not build: the strip's two sideways pans claiming one drag (I11), and a pop opened from a source that is
  not a thing showing a sentence and no choices (interaction map, "to check"). Record what the device shows.
