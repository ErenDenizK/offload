# ios/ — the real app

Three parts, from most to least verified:

| Part | What it is | Verified how |
|---|---|---|
| `OffloadCore/` | Model (versioned), operations, strict JSON parser, validator, reducer with undo and idempotent batches, tr/en/mixed dates, planner, day summary | `swift build` + `swift test` on Linux (81 tests, 424 cases incl. seeded fuzzing), zero warnings |
| `OffloadKit/` | Claude client (`Interpreter`), the assistant's tool loop (`Assistant`, `Conversation`, `Simulator`, `Offers`), the slice's `Session` state machine, offline queue, usage log, snapshot store, home/pop derivations, speech protocol + `TypedEngine` | `swift build` + `swift test` on Linux (110 tests, 186 cases), zero warnings; it also checks the app's String Catalogs |
| `Offload/` | The SwiftUI app (iOS 26, dark only, Swift 6 strict concurrency) | **Not compiled here** (no Xcode on Linux). `Words.swift` and `AppModel.swift` were type-checked on Linux with stubs for the Apple-only parts; every Apple API used was looked up in Apple's documentation |

Run the tests:

    export PATH=/opt/swift/usr/bin:$PATH
    (cd OffloadCore && swift test) && (cd OffloadKit && swift test)

`OFFLOAD_RECORD=1 swift test` rewrites `OffloadKit/Tests/OffloadKitTests/Fixtures/request_snapshot.json`
after a deliberate change to the request (review the diff first).

## How the slice works

speak → `SpeechEngine` streams partial words onto the stage → "Tamam" → the words are **held in the
offline queue before any call** → `Interpreter` sends one Messages API request (`claude-haiku-5-5`,
`output_config.format` = the operations schema, effort `low`, the fixed system prompt cached) → the
answer is decoded strictly into OffloadCore operations → the reducer applies them (bad ops are skipped)
→ the things appear on home, the bot says one line, "Geri al" undoes the whole placing.

The assistant (stage 1, `docs/research/assistant.md`, DL §47): the fast answer also carries `route`. On
`assistant` its ops are dropped and the same held words go to the tool loop (`Assistant` +
`Conversation`, same model by default: Haiku 5.5 for both paths, `ModelConfig`). Two code rules decide
by state, not words: inside a conversation (an open card, 2 minutes after the assistant's turn or an
undo) his words go straight to the assistant; a capture whose dry run changes things he did not name
becomes a proposal card. A card's "Evet" applies the draft as one undoable, idempotent utterance; on
opening, `Offers` may show one quiet offer (code only). Costs are estimates until `UsageLog` measures
them: with Haiku 5.5 on both paths a capture is about $0.0003 and an assistant exchange (1–2 requests,
cached tools and system) about $0.001–0.002, so a heavy day stays around a few cents.

Every failure is a typed state with one calm line (`InterpretFailure` → `Words.failure`):
offline, timeout, no key, key rejected, spend limit, busy (429 / 529 / 5xx) keep the words in the queue
and place them later (on network return, on launch, after a key is saved); refusal, cut-off, malformed or
a bad request keep the words on the stage to say again, and set them aside (never silently lost).

Language: Turkish is the development language, English the second. All UI strings are in
`Offload/Offload/Localizable.xcstrings`, the usage descriptions in `InfoPlist.xcstrings`; dates, times,
numbers, hours and money go through Foundation formatters with the current locale. The bot's line comes
from the model in the app's language (`InterpreterConfig.language`). The date table the model copies from is
keyed by `DateLanguage` (`DateTables.table(for:)`: tr, en, mixed, from the core's tables); both app
languages still send the Turkish table, since he speaks Turkish with English words. Date words the model
sends as `when_said` / `deadline_said` are resolved by the core (mixed table by default). The model sends both his words and
its value for every date. The Session places the rest of the utterance at once, then asks each unsettled
date in `Phase.dateQuestion` (candidates as choices via `.pickDate`, or a spoken or typed answer read by
the same resolver; `.dismiss` leaves the field empty), then runs the placing tour. Undo covers all of it.
The stage renders it (`StageView`: "Hangisi?" with the candidates as choices, "Ne zaman?" without, the
keyboard and mic for an answer, "Kalsın"); like every view, not compiled here.

Persistence is a single JSON file (`SnapshotStore`, atomic writes, complete file protection on iOS),
not SwiftData: the core's types are already Codable and this way it is tested here (decision log §45).

## Verified vs unverified

Verified on Linux: everything in OffloadCore and OffloadKit — request shape (snapshot), headers,
schema limits, response parsing (thinking block first, nulls, partial rejections), every HTTP status
and transport failure, refusal and `max_tokens`, the 24 capture cases converted to the new schema
(`Fixtures/capture_cases_v2.jsonl`) both through the parser and through the whole session, the state
machine, queue, usage cost, store, header/day line/pop derivations, and the String Catalogs (every key
used exists in tr and en, placeholders match, no exclamation marks).

Confirmed in the official docs but compiled only by Xcode: the Messages API shape
(platform.claude.com: messages, structured outputs, errors; API version `2026-10-21`), SpeechAnalyzer /
SpeechTranscriber / DictationTranscriber / AssetInventory / AnalyzerInput, AVAudioEngine tap,
AVAudioConverter, AVAudioSession, AVAudioApplication, SFSpeechRecognizer, Keychain (SecItem*),
NWPathMonitor, the SwiftUI and Foundation APIs used, privacy manifest keys and the UserDefaults reason
code `CA92.1`.

### UNVERIFIED (4 in code, 9 outside code)

1. `Offload/Offload/Platform/AppleSpeechEngine.swift:67` — whether the Speech module types are Sendable, which Swift 6 needs to pass them from the actor to `AssetInventory` / `SpeechAnalyzer` async calls.
2. `Offload/Offload/Platform/AppleSpeechEngine.swift:164` — the audio tap closure under Swift 6 (nonisolated on purpose) and the mutable `consumed` captured by the converter's input block.
3. `Offload/Offload/Platform/AppleSpeechEngine.swift:189` — whether SpeechAnalyzer needs speech-recognition authorization at all (asked anyway).
4. `Offload/Offload.xcodeproj/project.pbxproj` — hand-written (objectVersion 77, file-system-synchronized group, two local packages). If it does not open, use the fallback below.
5. The `INFOPLIST_KEY_ITSAppUsesNonExemptEncryption` and `INFOPLIST_KEY_UIUserInterfaceStyle` build settings (that Xcode turns them into Info.plist keys).
6. That Xcode's String Catalog uses the same keys as the test assumes (`String(localized: "a \(x)")` → key `a %@`).
7. Whether the API accepts the flat operations schema as is (`["string","null"]` unions with `format: date`, the descriptions); it is within the documented limits (20 optional, 5 unions) but no call was made from here.
8. `OffloadKit/Package.swift` resources: that Xcode bundles `Sources/OffloadKit/Prompts/` for `Bundle.module` in the app as SwiftPM does on Linux (if not, both prompts come back empty; `RequestTests` would catch it on the Mac).
9. **Needs a real API key:** that the assistant request is accepted as built (`tools` with strict tools plus the non-strict `simulate`, `tool_choice: {type: auto, disable_parallel_tool_use: true}`, `output_config.effort` with tools, top-level and system `cache_control`); the shapes follow the docs read 2026-11-29 (cited in `Assistant.swift`), no call was made from here.
10. **Needs a real API key:** routing accuracy (`route`) on his real utterances: the 24 capture cases plus about 20 question and planning lines; and whether Haiku 5.5 at effort `low` makes usable proposals (the owner chose Haiku for both paths; `ModelConfig` switches the assistant to Sonnet 5.5 for a comparison).
11. **Needs a real API key:** cache hits (`cache_read_input_tokens` > 0 from the second assistant request), latency p50/p90, and the real cost per day from `UsageLog`.
12. `OffloadKit/Package.swift` now also has an `Evals` executable target; that Xcode ignores it when the app links the `OffloadKit` library product (it should; no app file changed).
13. `Offload/Offload/Views/StageView.swift` — the proposal card, the assistant turn and the conversation lines: not compiled here (SwiftUI); `AppModel.swift` and `Words.swift` type-check on Linux with stubs.

Known limit: the system keyboard's own mic key stays visible in the text field (iOS gives no way to hide
it); the app never uses it.

## İlk kurulum (Eren için)

Gerekenler:

1. Bir Mac.
2. Mac'te Xcode 26 (App Store'dan, ücretsiz).
3. iOS 26 yüklü bir iPhone ve kablosu.
4. Bir Apple ID (Apple Developer Program üyeliği gelince onu kullan).
5. Claude Console'da bu uygulama için ayrı bir API anahtarı ve aylık harcama sınırı.

Kurulum:

1. Depoyu Mac'e indir (GitHub Desktop ya da `git clone`).
2. Finder'da `ios/Offload/Offload.xcodeproj` dosyasına çift tıkla.
3. Xcode paketleri çözene kadar bekle (sol altta "Resolving packages" biter).
4. Soldaki listede en üstteki mavi "Offload" simgesine tıkla.
5. "Signing & Capabilities" sekmesini aç.
6. "Team" menüsünden kendi Apple ID'ni seç (yoksa "Add an Account…" ile ekle).
7. "Bundle Identifier" alanına benzersiz bir ad yaz, örneğin `com.erendenizk.offload`.
8. iPhone'u kabloyla Mac'e tak.
9. iPhone'da "Bu bilgisayara güven" sorusuna "Güven" de ve şifreni gir.
10. iPhone'da Ayarlar → Gizlilik ve Güvenlik → Geliştirici Modu'nu aç (telefon yeniden başlar).
11. Xcode'un üst ortasındaki cihaz menüsünden iPhone'unu seç.
12. Sol üstteki ▶ (Run) düğmesine bas.
13. Telefonda "güvenilmeyen geliştirici" uyarısı çıkarsa: Ayarlar → Genel → VPN ve Aygıt Yönetimi → kendi Apple ID'ne dokun → Güven.
14. Uygulama açılınca sağ üstteki dişliye dokun.
15. Claude anahtarını yapıştır ve "Kaydet"e bas.
16. "Sına"ya bas; "Anahtar çalışıyor." görmelisin.
17. Ayarları kapat, mikrofon düğmesine bas, izinlere "İzin Ver" de.
18. İlk cümle olarak şunu söyle: "Yarın akşam annemi arayacağım, bir de cumaya kadar kirayı ödemem lazım."
19. "Tamam"a bas; iki şey ana ekrana yerleşmeli ve bot tek bir cümle söylemeli.

Derleme hatası çıkarsa:

1. Xcode'da sol paneldeki ünlem (Issue navigator) simgesine tıkla.
2. Listedeki **ilk** kırmızı hatayı seç.
3. Hatanın tam metnini ve hangi dosya ile satırda olduğunu kopyala.
4. Bunu lead'e gönder (ekran görüntüsü değil, metin olarak).
5. Telefonda "Bu telefonda Türkçe konuşma tanıma yok" yazarsa Ayarlar'da motoru "Apple dikte modeli" yap ve tekrar dene; o da olmazsa yazarak kullan ve bunu lead'e söyle.

## Fallback: create the project by hand

If `Offload.xcodeproj` does not open or does not build for reasons in the project file itself:

1. Create an empty folder `ios/Fallback`.
2. Xcode → File → New → Project… → iOS → App → Next.
3. Product Name `Offload`, Interface SwiftUI, Language Swift, Testing System None, Storage None → Next.
4. Save it in `ios/Fallback`; untick "Create Git repository".
5. In the project navigator, select the template's yellow/blue `Offload` folder → Delete → Move to Trash.
6. Drag the folder `ios/Offload/Offload` from Finder onto the project in the navigator; untick "Copy items if needed", choose "Create folders", tick target Offload → Finish.
7. File → Add Package Dependencies… → Add Local… → choose `ios/OffloadCore` → Add Package → target Offload.
8. Repeat with `ios/OffloadKit`.
9. Target Offload → General: Minimum Deployments iOS 26.0; iPhone only; Orientation Portrait only.
10. Build Settings: Swift Language Version 6; Strict Concurrency Checking Complete; Default Actor Isolation nonisolated (as in the hand-written project); Localization Prefers String Catalogs Yes.
11. Info tab, add: Privacy - Microphone Usage Description; Privacy - Speech Recognition Usage Description (the Turkish texts are in `InfoPlist.xcstrings`); App Uses Non-Exempt Encryption = NO; Appearance = Dark.
12. Project → Info → Localizations: set Turkish as development language, add English.
13. Then follow "İlk kurulum" from step 4.

## Apple's required standards (done)

Privacy manifest `PrivacyInfo.xcprivacy` (no tracking; text sent to the Claude API as Other User
Content for app functionality, not linked; audio processed on device and not collected; UserDefaults
`CA92.1`); microphone and speech-recognition purpose strings (tr + en); App Transport Security at its
default (HTTPS only); app icon slot with a plain placeholder icon and an accent colour; generated launch
screen; portrait only; iPhone only; no background modes; no private APIs; export compliance
`ITSAppUsesNonExemptEncryption = NO` (only standard HTTPS). Accessibility defaults kept: real `Button`s
and `Text`, labels on icon buttons, springs replaced by a short fade when Reduce Motion is on.

## Still needed before App Store review (later)

- [ ] A privacy policy URL (App Store Connect) that says: text goes to Anthropic, audio stays on the phone.
- [ ] App Privacy answers in App Store Connect matching the privacy manifest.
- [ ] Screenshots (6.9" iPhone) and an app description, in Turkish and English.
- [ ] A real app icon.
- [ ] Review notes: the app needs the user's own Claude key; give the reviewer a test key with a low spend limit.
- [ ] Age rating questionnaire.
- [ ] Account deletion: not applicable (no accounts; "Bütün verileri sil" erases everything on the phone).

## Mac side: requirements

Xcode 27.2 (iOS 27.2 simulators). For `design/compare.py` on the Mac: Pillow 11.3.0 and NumPy 2.0.2, installed with
`python3 -m pip install --user pillow numpy` into the system Python 3.9 (approved by Eren, 2026-11-29).
Capture: `ios/scripts/capture_sim.sh`; captures go to the git-ignored `ios/.shots/`, reports to `ios/reports/`.
