# Privacy and store texts, 2026-12-09 (ROUTE F5)

Written from what the code does today, each claim checked by reading the code (file and line given in
section 0). Two variants: **own key** (today: his own Claude API key, straight to Anthropic) and **relay**
(per `ios/OffloadKit/RELAY_CONTRACT.md`: requests pass through the owner's small server, which stores no
content; its code was merged in `relay/` while this was written, and is not deployed). Section (d) lists what could not be verified and where the code
contradicts what these texts want to say; sentences that are true only after a fix carry the fault's
number, for example [F2].

## 0. What the code does (the facts behind every sentence)

| Question | Answer | Where |
|---|---|---|
| Where is speech recognised, with which API | On the phone, with Apple's `SpeechAnalyzer` and its `SpeechTranscriber` module, falling back to `DictationTranscriber` when the first has no model for the language. The model is downloaded once through `AssetInventory`. The keyboard's dictation is never used. | `ios/Offload/Offload/Platform/AppleSpeechEngine.swift:55-91` |
| Is it forced on-device | There is no flag to force it: `SpeechAnalyzer` and its modules are Apple's on-device API, with locally installed models. The code never uses `SFSpeechRecognizer` for recognition (only to ask for the speech permission, `:216-229`). No audio file is written anywhere (no `AVAudioFile`, no recorder in the code). | same file; whole-repo search |
| Which language is recognised | The setting "Konuştuğun dil": Turkish (tr-TR) or English (en-US). | `AppleSpeechEngine.swift:59`, `Views/SettingsView.swift:235-247` |
| What is sent to Anthropic | One request per round of the agent's turn, `POST https://api.anthropic.com/v1/messages`, model `claude-sonnet-5-5`. Body: the system prompt and tools (the same for everyone), and the conversation: his words, the current date and time, a date table on the first turn, and, whenever his things changed since the last turn, a view of his list (up to 60 things over 14 days: titles, areas, days, times, deadlines, groups, works and their shares, reminder minutes; up to 15 waiting things; things closed today). Notes are sent when the agent asks for one thing in full. Earlier turns of the same conversation are resent with each request. | `ios/OffloadKit/Sources/OffloadKit/Agent.swift:100`, `:423-450`; `Conversation.swift:16-18`, `:96-123`; `AgentView.swift:9-47`, `:93-105` |
| How long a conversation lasts | It starts again after ten silent minutes, after 16 turns, or at a new day. | `Conversation.swift:16-18`, `:86-91` |
| When is it sent | When he finishes speaking or typing; again when held words are retried (after a wait, or when the network comes back). Taps in a pop, yes and no, and undo are applied on the phone and only told to the agent with his next words. "Sına" sends `GET /v1/models/{model}` with the key and no content. | `Session.swift:424-445`; `AppModel.swift:206-208`, `:660-670`; `Agent.swift:376-381` |
| What authenticates it | His key in the `x-api-key` header (own key); an install token in `offload-install-token` (relay). | `Agent.swift:393-400` |
| Where data is stored | `Application Support/Offload/snapshot.json` (his things, held words, the last bot line, usage, an on-device trace), written with complete file protection (unreadable while the phone is locked). Beside it: `meter.json`, `evidence.json`, `requests.json` (codes, counts and timings, no words), protected until first unlock. | `ios/OffloadKit/Sources/OffloadKit/Persistence.swift:15-18`, `:51-62`; `Platform/Meter.swift:31`; `Platform/Evidence.swift:6-40`; `Platform/RecordingTransport.swift:4-44` |
| Does a thing keep his words | Each thing keeps the utterance id it came from (`source`), not the sentence. The trace keeps the length, a salted hash and the language of each utterance; the words only when a developer switch is on (off by default). | `OffloadCore/Model.swift:158-159`; `OffloadKit/Trace.swift:60-83`; `Session.swift:259-262` |
| The key | Keychain, this device only, not synced, readable only while unlocked. Never logged. | `Platform/Keychain.swift:4-36` |
| iCloud | No CloudKit, no iCloud Drive. The snapshot is not excluded from the phone's own backup, so an iCloud or computer backup includes it like any app's data. The Keychain item is `ThisDeviceOnly` and is not in backups. | whole-repo search for `isExcludedFromBackup` (none); `Keychain.swift:34` |
| Developer log | Every request and response body, on the phone only (`Application Support/Offload/devlog/`), capped at 300 files and 40 MB. On by default in Debug builds, off by default in Release, and its switch exists only in Debug builds. Never sent anywhere. | `Platform/DevLog.swift:1-31`; `Views/SettingsView.swift:544-546` |
| Analytics, crash reporting, third-party SDKs | None. The project links only its own two local packages; no network code other than the one `URLSessionTransport` to the API. | `Offload.xcodeproj/project.pbxproj:161-162`, `:462-471`; `OffloadKit/URLSessionTransport.swift` |
| What "delete everything" removes | The snapshot and its unreadable copies, the meter, evidence, request facts, the developer log, the export copy, the key, a sample day, and cancels a turn in flight. It does **not** reset settings in UserDefaults. | `AppModel.swift:543-570`; `Persistence.swift:64-73` |
| Export | "Hepsini bir dosyaya al" writes the snapshot as JSON to a temporary file for the share sheet. | `AppModel.swift:695-701` |
| Notifications, memory | Not built. The pages exist; nothing is sent or stored by them. | `Views/SettingsView.swift:204-232` |

## (a) Privacy text

### (a1) For the "Hakkında" page (short)

**Own key, Turkish**

> **Gizlilik**
>
> Söylediğini bu telefon yazıya çevirir. Ses kaydedilmez ve telefondan çıkmaz.
>
> Bir şey söylediğinde ya da yazdığında, onu yerine koyabilmem için cümlen, o anın tarihi ve saati, bu konuşmada daha önce söylediklerin ve listenin o anki hâli (şeylerin adları, günleri, saatleri, teslimleri, gerektiğinde notları) Anthropic'in Claude'una gider. Bunlar senin Claude anahtarınla, senin Anthropic hesabın üzerinden gider ve Anthropic'in kurallarına tabidir.
>
> Şeylerin ve bekleyen sözlerin yalnızca bu telefonda, telefon kilitliyken açılamayan bir dosyada durur. Telefonunun yedeği açıksa bu dosya da o yedekte olur. Claude anahtarın yalnızca bu telefonun Anahtar Zinciri'nde durur; yedeğe girmez.
>
> Reklam, izleme, analiz ya da hata raporu aracı yok.
>
> Ayarlar'da, Verin sayfasından hepsini bir dosyaya alabilir ya da hepsini silebilirsin. Silince bu telefondaki her şey gider: şeyler, bekleyen sözler, kayıtlar, anahtar ve ayarlar. [F2]

**Own key, English**

> **Privacy**
>
> This phone turns what you say into text. The audio is not recorded and does not leave the phone.
>
> When you say or type something, so I can put it in its place, your sentence, the date and time, what you said earlier in this conversation and how your list stands (the names of your things, their days, times, deadlines, and their notes when needed) go to Claude, by Anthropic. They go with your own Claude key, through your own Anthropic account, under Anthropic's terms.
>
> Your things and the words waiting to be placed stay only on this phone, in a file that cannot be opened while the phone is locked. If your phone is backed up, that file is in the backup. Your Claude key stays only in this phone's Keychain and is not backed up.
>
> No ads, no tracking, no analytics, no crash reporting tools.
>
> In Settings, under Your data, you can put everything in a file or delete everything. Deleting removes everything on this phone: your things, waiting words, logs, the key and the settings. [F2]

**Relay, Turkish** (the second paragraph and the key sentence change; the rest as above)

> Bir şey söylediğinde ya da yazdığında, onu yerine koyabilmem için cümlen, o anın tarihi ve saati, bu konuşmada daha önce söylediklerin ve listenin o anki hâli (şeylerin adları, günleri, saatleri, teslimleri, gerektiğinde notları) önce Offload'un küçük sunucusundan geçer, oradan Anthropic'in Claude'una gider. Sunucu bunların hiçbirini saklamaz; günlük sınır için yalnızca isteğin saatini, sonucunu ve boyutunu, bu kurulumun numarasının bir özetiyle tutar. Anthropic onları kendi kurallarına göre işler. [V3]
>
> Şeylerin ve bekleyen sözlerin yalnızca bu telefonda, telefon kilitliyken açılamayan bir dosyada durur. Telefonunun yedeği açıksa bu dosya da o yedekte olur. Bu telefonda bir anahtar yok; yalnızca bu kuruluma ait bir numara, Anahtar Zinciri'nde durur. [V3]

**Relay, English**

> When you say or type something, so I can put it in its place, your sentence, the date and time, what you said earlier in this conversation and how your list stands (the names of your things, their days, times, deadlines, and their notes when needed) pass through Offload's small server and go on to Claude, by Anthropic. The server keeps none of it; for the daily limit it keeps only the time, result and size of each request, with a scrambled form of this installation's number. Anthropic handles it under its own terms. [V3]
>
> Your things and the words waiting to be placed stay only on this phone, in a file that cannot be opened while the phone is locked. If your phone is backed up, that file is in the backup. There is no key on this phone; only a number for this installation, kept in the Keychain. [V3]

### (a2) For the store listing (the privacy policy page the listing links to)

**Own key, Turkish**

> **Offload gizlilik**
>
> Offload, söylediğini sakin bir güne çeviren bir uygulamadır. Bu sayfa hangi verinin nerede durduğunu ve nereye gittiğini anlatır.
>
> **Ses.** Konuşma, telefonun kendi konuşma tanımasıyla (Apple'ın cihaz üstü SpeechAnalyzer'ı) yazıya döner. Ses kaydedilmez, saklanmaz, hiçbir yere gönderilmez. Mikrofon yalnızca sen konuşurken açıktır.
>
> **Claude'a giden.** Her söylediğinde ya da yazdığında, onu yerine koymak için şunlar Anthropic'in Claude API'sine gider: cümlen; tarih ve saat; aynı konuşmadaki önceki cümlelerin ve cevaplar (on dakika sessiz kalınca, 16 turdan sonra ya da gün dönünce konuşma baştan başlar); listen değiştiyse listenin o anki hâli (en çok 60 şey: adları, alanları, günleri, saatleri, teslimleri, grupları, iş payları); gerektiğinde tek bir şeyin notu. Bunlar senin kendi Claude API anahtarınla gönderilir, yani senin Anthropic hesabına bağlıdır ve Anthropic'in ticari koşullarına ve gizlilik politikasına tabidir. Anthropic'in bu verileri ne kadar tuttuğu ve modellerini eğitmekte kullanmadığı, onun koşullarında yazar. [V1]
>
> **Telefonda kalan.** Şeylerin, bekleyen sözlerin, kullanım sayıları ve sözlerini içermeyen kısa teknik kayıtlar (uzunluk, süre, hata kodu) yalnızca bu telefonda, uygulamanın kendi klasöründe durur. Ana dosya telefon kilitliyken açılamaz. Telefonunun iCloud ya da bilgisayar yedeği açıksa bu dosyalar da o yedeğe girer. Claude anahtarın yalnızca bu telefonun Anahtar Zinciri'nde durur; eşitlenmez, yedeğe girmez, hiçbir kayda yazılmaz.
>
> **Yok olanlar.** Hesap, reklam, izleme, analiz, hata raporlama ya da üçüncü taraf yazılım kiti yok. Uygulama Anthropic dışında hiçbir sunucuya bağlanmaz. Konuşma tanıma için dil modelini telefon bir kez Apple'dan indirir.
>
> **Senin elinde.** Ayarlar'da, Verin sayfasında hepsini bir JSON dosyasına alabilirsin. "Bütün verileri sil" bu telefondaki her şeyi siler: şeyler, bekleyen sözler, kayıtlar, Claude anahtarı ve ayarlar; geri getirilemez. [F2] Anthropic'e daha önce gitmiş olanı bu düğme silemez; o, Anthropic'in koşullarına göre işlenir.
>
> **İletişim.** [geliştiricinin e-posta adresi, Eren'den] [V6]

**Own key, English**

> **Offload privacy**
>
> Offload turns what you say into a calm day. This page says what data stays where, and what goes where.
>
> **Audio.** Speech is turned into text by the phone's own speech recognition (Apple's on-device SpeechAnalyzer). The audio is not recorded, not stored and not sent anywhere. The microphone is on only while you speak.
>
> **What goes to Claude.** Each time you say or type something, so it can be put in its place, the following goes to Anthropic's Claude API: your sentence; the date and time; earlier sentences and answers of the same conversation (a conversation starts again after ten silent minutes, after 16 turns, or at a new day); if your list changed, how it stands now (up to 60 things: names, areas, days, times, deadlines, groups, shares of a work); and the note of one thing when needed. This is sent with your own Claude API key, so it is tied to your own Anthropic account and falls under Anthropic's commercial terms and privacy policy. How long Anthropic keeps it, and that it does not train its models on it, is stated in its terms. [V1]
>
> **What stays on the phone.** Your things, the words waiting to be placed, usage counts and short technical records without your words (length, timing, error codes) stay only on this phone, in the app's own folder. The main file cannot be opened while the phone is locked. If your phone is backed up to iCloud or a computer, these files are in that backup. Your Claude key stays only in this phone's Keychain; it is not synced, not backed up and never written to any log.
>
> **What there is none of.** No account, ads, tracking, analytics, crash reporting or third-party software kits. The app connects to no server other than Anthropic's. The phone downloads the speech model once from Apple.
>
> **In your hands.** In Settings, under Your data, you can put everything in a JSON file. "Delete all data" deletes everything on this phone: your things, waiting words, records, the Claude key and the settings; it cannot be undone. [F2] It cannot delete what was already sent to Anthropic; that is handled under Anthropic's terms.
>
> **Contact.** [the developer's email address, from Eren] [V6]

**Relay, Turkish** (replaces the "Claude'a giden" paragraph and the key sentence)

> **Claude'a giden.** Her söylediğinde ya da yazdığında, onu yerine koymak için yukarıda sayılanlar (cümlen; tarih ve saat; aynı konuşmanın öncesi; listenin o anki hâli; gerektiğinde bir notun) önce Offload'un sunucusuna, oradan Anthropic'in Claude API'sine gider. Sunucu bunları olduğu gibi iletir ve hiçbirini saklamaz. Günlük kullanım sınırı ve fatura için her istekte yalnızca şunu tutar: bu kurulumun numarasının geri çözülemeyen bir özeti, saat, sonuç kodu, model adı ve kullanılan birim sayısı. Bunlar senin adınla ya da hesabınla bağlı değildir; hesap yoktur. Anthropic gelenleri, Offload'un hesabı üzerinden, kendi ticari koşullarına göre işler. [V1] [V3]
>
> Bu telefonda Claude anahtarı yoktur; yalnızca bu kuruluma ait bir numara Anahtar Zinciri'nde durur. [V3]

**Relay, English**

> **What goes to Claude.** Each time you say or type something, so it can be put in its place, what is listed above (your sentence; the date and time; the earlier part of the same conversation; how your list stands; a note when needed) goes first to Offload's server and from there to Anthropic's Claude API. The server passes it on unchanged and keeps none of it. For the daily limit and the bill it keeps, per request, only: a one-way scrambled form of this installation's number, the time, the result code, the model name and the number of units used. None of this is tied to your name or an account; there is no account. Anthropic handles what it receives, under Offload's account, according to its commercial terms. [V1] [V3]
>
> There is no Claude key on this phone; only a number for this installation is kept in the Keychain. [V3]

## (b) App Store privacy "nutrition label"

Apple's rule (App Privacy Details): data is "collected" when it leaves the device in a way that the
developer or a partner can access for longer than needed to serve the request in real time. Anthropic
keeps API data for a period under its terms [V1], so what is sent to it counts as collected, through a
partner.

| Data type | Own key | Relay | Reasoning |
|---|---|---|---|
| User Content: Other User Content | Collected. Purpose: App Functionality. Linked to the user: **Yes**. Tracking: No. | Collected. App Functionality. Linked: **No**. Tracking: No. | His sentences and his list's titles and notes are the content. Own key: it goes under his own Anthropic account, which knows who he is, so the honest answer is "linked". Relay: one owner account for everyone, no account in the app, the relay keeps no bodies; nothing ties the content to him. |
| User Content: Audio Data | Not collected | Not collected | Recognised on the phone; no audio file, no upload (`AppleSpeechEngine.swift`). |
| Identifiers: Device ID | Not collected | Collected. App Functionality. Linked: No. Tracking: No. | The relay keeps a hash of the per-install token to apply the daily cap. An app-made per-install identifier belongs here. "Not linked" holds only for anonymous tokens; the tester tokens in `relay/` carry a name [V3]. TestFlight builds need no label. |
| Usage Data: Product Interaction | Not collected | Collected. App Functionality. Linked: No. Tracking: No. | The relay keeps, per request, time, status, model and token counts. Conservative: this is a record of use. |
| Diagnostics (crash, performance, other) | Not collected | Not collected | No crash SDK. The developer log, evidence and request facts stay on the phone and are never sent (`DevLog.swift`, `Evidence.swift`, `RecordingTransport.swift`). Apple's own opt-in crash sharing is not the app's collection. |
| Contact Info, Health and Fitness, Financial Info, Location, Sensitive Info, Contacts, Browsing History, Search History, Purchases, Other Data | Not collected | Not collected | Not read by the app. Note: what he says may contain anything, including health or contacts; that is still "Other User Content", not a separate category, because the app never asks for or reads those types. |
| Data used to track you | None | None | No tracking, no tracking domains (`PrivacyInfo.xcprivacy`). |

The privacy manifest must match the label: today it declares Other User Content as not linked
(`ios/Offload/Offload/PrivacyInfo.xcprivacy:22-36`). For a public release with own key, change Linked to
true; for the relay, add Device ID and Product Interaction. [F7]

## (c) Store page, first draft

Name: **Offload** (30 characters at most; availability not checked [V6]).

| Field | Turkish | English |
|---|---|---|
| Subtitle (30) | Söyle, unut, ben tutuyorum. (27) | Say it. I'm holding it. (23) |
| Promotional text (170) | Aklındakini söyle; Offload onu sakin bir güne çevirir: bugün ne var, ne sığıyor, ne bekleyebilir. Sen unutabilirsin, o tutuyor. (127) | Say what is on your mind and Offload turns it into a calm day: what is on today, what fits, what can wait. You can forget it; it is held. (137) |
| Keywords (100) | yapılacaklar,liste,sesli not,sesle plan,gün planı,ajanda,teslim,ödev,düzen,zihin,yük,boşalt,sakin (97) | to do,todo,list,voice,planner,day plan,capture,brain dump,deadline,homework,calm,speak,notes (92) |

Keywords leave out "hatırlatma" / "reminder", "takvim" / "calendar" and "görev": the first two are not
built, the third is never used.

### Description, Turkish (own key)

> Aklındakini söyle; Offload onu senin için tutsun.
>
> Kafan doluyken bir şeyi not etmek, aklında tutmaktan zor gelir: nereye, ne zaman, ne kadar ayrıntılı. Offload bu kararları senden istemez. Bota dokun ve konuş: "yarın sabah dişçiyi ara, cuma kargo gitmeli." Her şeyi yerine koyar ve nereye koyduğunu tek bir cümleyle söyler.
>
> Ekranın üstünde tek bir cümle günün nasıl olduğunu söyler: "Bugün hafif.", "Hepsi bugüne sığıyor.", "Bugüne hepsi sığmıyor." Altında bugünün şeyleri, saatli olanlar, yaklaşan teslimler ve bekleyenler durur. Gerisi görünür biçimde tutulur.
>
> Neler yapar
> - Türkçe ya da İngilizce konuşursun; ses bu telefonda yazıya döner. İstersen yazarsın.
> - Şeyleri günlere, saatlere ve teslimlere koyar; birkaç güne yayılan işleri günlere böler.
> - Bir şeye dokununca bitirebilir, bugünden çıkarabilir, başka güne alabilir ya da bırakabilirsin. İstersen bunu da söylersin.
> - Bir değişiklikten hemen sonra geri alabilirsin.
> - Bağlantı yoksa söylediğin bekler; bağlantı gelince yerine konur.
> - Saati geçen bir şey kırmızıyla değil, sade bir bilgiyle görünür: "dün 15:00".
> - Taş ve su: iki koyu, dokulu ortam.
>
> Neler yapmaz
> Seri saymaz, puan vermez, övmez, azarlamaz. Reklam ve izleme yok.
>
> Gerekenler
> iOS 26. Konuşma tanıma için telefon dil modelini bir kez indirir. Offload, söylediğini anlamak için Anthropic'in Claude'unu kullanır ve şimdilik senin kendi Claude API anahtarını ister; kullanım ücretini Anthropic senin hesabına yazar.
>
> Gizlilik
> Şeylerin bu telefonda durur. Söylediğin cümle ve listenin o anki hâli, yerine konması için Claude'a gider. Ayrıntılar uygulamanın Hakkında sayfasında.

Relay variant: the "Gerekenler" paragraph becomes:

> Gerekenler
> iOS 26. Konuşma tanıma için telefon dil modelini bir kez indirir. Offload, söylediğini anlamak için Anthropic'in Claude'unu kullanır. Hesap ya da anahtar gerekmez; her kurulumun günlük bir kullanım sınırı vardır.

### Description, English (own key)

> Say what is on your mind; Offload holds it for you.
>
> When your head is full, writing something down costs more than keeping it in mind: where, when, how much detail. Offload does not ask you for those decisions. Touch the bot and talk: "call the dentist tomorrow morning, the parcel has to go by Friday." It puts everything in its place and says where in one sentence.
>
> At the top, one sentence says how the day is: "Today is light.", "It all fits today.", "Not all of it fits today." Below it are today's things, the ones at a set time, deadlines coming up and things waiting. The rest is visibly held.
>
> What it does
> - Speak in Turkish or English; this phone turns the audio into text. Or type.
> - Puts things on days, at times and on deadlines; spreads a larger piece of work over days.
> - Touch a thing to close it, take it off today, move it to another day or let it go. Or just say so.
> - Undo right after a change.
> - Without a connection, what you said waits and is placed when the connection is back.
> - Something whose time has passed shows as a plain fact, never in red: "yesterday 3:00 PM".
> - Stone and water: two dark, textured surroundings.
>
> What it does not do
> No streaks, no scores, no praise, no scolding. No ads, no tracking.
>
> What you need
> iOS 26. The phone downloads the speech model once. Offload uses Claude, by Anthropic, to understand what you say, and for now asks for your own Claude API key; Anthropic bills the use to your account.
>
> Privacy
> Your things stay on this phone. Your sentence and how your list stands go to Claude so they can be put in place. Details are on the app's About page.

Relay variant:

> What you need
> iOS 26. The phone downloads the speech model once. Offload uses Claude, by Anthropic, to understand what you say. No account or key is needed; each installation has a daily limit.

### "What to test" for the first testers

**Turkish**

> Offload'u bir hafta, gerçek günlerinle kullan. İlk açılışta Ayarlar'da, Bot sayfasından Claude anahtarını gir ve "Sına" ile dene.
>
> Bakmanı istediklerimiz:
> - Aklına geldiği gibi konuş: birkaç şeyi tek cümlede, yarım cümleyle, gün ve saat söyleyerek ya da söylemeden. Her şey doğru yere gitti mi, bot nereye koyduğunu doğru söyledi mi?
> - Bir şeye dokun: bitir, "Bugün değil" de, başka güne al, bırak. Sonra aynısını konuşarak yap.
> - Bir değişiklikten hemen sonra geri al.
> - Uçak modunda bir şey söyle, sonra bağlantıyı aç. Söylediğin yerine kondu mu?
> - Ayarlar'da konuştuğun dili İngilizce yap ve birkaç şey söyle.
> - Üstteki cümle günün nasıl olduğunu doğru söylüyor mu?
> - Bir şey seni sıkıştırdı mı, suçlu hissettirdi mi, bekletti mi? En çok bunu bilmek istiyoruz.
>
> Henüz yok: hatırlatmalar ve bildirimler, botun seni hatırlaması, başka cihazla eşitleme. Ekran görüntüsü alınca TestFlight geri bildirim gönderme yolu açılır; bir cümle yeter.

**English**

> Use Offload for a week, with your real days. On first launch, go to Settings, the Bot page, enter your Claude key and check it with "Test".
>
> Please look at:
> - Talk as things come to mind: several things in one sentence, half sentences, with or without a day and time. Did everything land in the right place, and did the bot say correctly where it put it?
> - Touch a thing: close it, choose "Not today", move it to another day, let it go. Then do the same by speaking.
> - Undo right after a change.
> - Say something in airplane mode, then turn the connection back on. Was it placed?
> - In Settings, set the language you speak to English and say a few things.
> - Does the sentence at the top say rightly how the day is?
> - Did anything press you, make you feel guilty, or make you wait? This is what we most want to know.
>
> Not there yet: reminders and notifications, the bot remembering you, sync with another device. Taking a screenshot opens TestFlight's feedback; one sentence is enough.

## (d) What could not be verified, and where the code contradicts the text

### Could not be verified from the code

| # | Claim | Why not | What would settle it |
|---|---|---|---|
| V1 | How long Anthropic keeps API inputs and outputs, and that it does not train on them by default | External terms; not in the repo, and the study `docs/research/key_cost_speed_2026-12-09.md` (section 3 b) also left it open | Read Anthropic's current commercial terms and privacy policy before publishing; quote the period in the policy page |
| V2 | That Apple's `SpeechTranscriber` and `DictationTranscriber` never send audio off the phone | Apple's design, not something the code can force; the code itself carries two `UNVERIFIED` notes (`AppleSpeechEngine.swift:185`, `:216`) | Apple's Speech documentation for iOS 26; a network capture on the phone while dictating |
| V3 | Everything about the relay as it will run: the install token in the Keychain, and what the host itself keeps | The server code in `relay/` (merged during this run, read briefly) stores no bodies: per token a record `{name, issued, revoked}` keyed by the token's SHA-256 (`relay/src/ledger.ts:72-76`, `:129-135`), daily counts of requests and dollars per token and in total (`ledger.ts:100-115`), and it writes one log line per request with the token id, status, time taken and token counts (`relay/src/relay.ts:193-204`, `index.ts:57`) to Cloudflare's log, kept under Cloudflare's terms. It has never run inside Cloudflare. **The per-tester token carries the name the owner gives it**, so while tokens are per tester the relay's records are tied to a person: the relay texts above ("not tied to your name") hold only once tokens are anonymous (App Attest, per the study). The app never selects `.relay` (`AgentConfig.connection` defaults to `.direct`, `Agent.swift:102`; `AppModel.swift:185-186` sets no connection) and has no code to obtain or store an install token | For testers: add "the token carries the name you were given it under" to the relay texts, or issue tokens without names. Before release: anonymous tokens, the app side built, Cloudflare's log retention checked |
| V4 | That testers' builds have the developer log off | Off only in Release (`DevLog.swift:22-30`). Phone installs use Debug (`ios/scripts/install_phone.sh:10`), where it is on and keeps full words and things on the phone | Confirm the TestFlight archive uses the Release configuration |
| V5 | That the snapshot is in iCloud backups | iOS behaviour for Application Support, not code | Apple's documentation on backups; the text already says it plainly |
| V6 | Name availability, privacy policy URL, support URL, contact address | Need an App Store Connect account and a hosted page | Eren (account, address); the policy text in (a2) is ready to host |
| V7 | Turkish speech on every iOS 26 phone | `SpeechTranscriber` lacked Turkish on the owner's phone and fell back to `DictationTranscriber` (`AppleSpeechEngine.swift:56-58`) | A test on a second phone model |
| V8 | That App Review accepts an app that needs the user's own API key | Review policy, not code | The relay removes the question |

### Where the code contradicts what the text wants to say (faults to fix)

| # | Fault | File and line | Fix |
|---|---|---|---|
| F1 | The data page says only "a sentence" leaves the phone; the list's view, the conversation so far and notes leave too | catalog `settings.data.note`; `Conversation.swift:113-117`; `AgentView.swift:12-47`, `:97` | New text in the strings audit (b) |
| F2 | "Delete everything" does not reset settings (bot name, how much it talks, notifications, speech language, sounds, haptics, world, fullness, engine, developer log switch), though its sentence and §75 say it does | `ios/Offload/Offload/AppModel.swift:543-570`; keys at `Views/SettingsView.swift:130-137`, `AppModel.swift:152-154`, `Platform/DevLog.swift:12` | Remove those UserDefaults keys in `.erase`; then the texts above are true |
| F3 | The agent's prompt tells it the app reminds him of timed things, but no notification code exists, so the bot can promise a reminder the app never sends | `ios/OffloadKit/Sources/OffloadKit/Prompts/agent_system.txt:26`; no `UNUserNotificationCenter` in `ios/Offload` | Build §74 before release, or take the line out of the prompt until it is built |
| F4 | The bot's name and "how much it talks" are stored but never reach the agent; the settings note promises the name works | `Views/SettingsView.swift:144-170`; catalog `settings.bot.note` | Send the name in the conversation, or hide the row until it does |
| F5 | "Bildiklerim" and "Bildirimler" pages are shown though nothing stands behind them (§73 hides one, §74 replaces the other) | `Views/SettingsView.swift:101-102`, `:204-232` | Hide both rows until built |
| F6 | With English chosen as the spoken language, the download and unsupported messages say "Türkçe", and the agent answers in the app's UI language, not the spoken one | `Platform/AppleSpeechEngine.swift:59`, `:71-74`; `AppModel.swift:185` | New strings in the audit (b); decide the language source (open note in §69) |
| F7 | The privacy manifest says Other User Content is not linked; with own key it is linked through his Anthropic account. It declares no Device ID or usage data, which the relay needs. Its comment says the developer log reads file sizes with `attributesOfItem`; whether that falls under a required-reason category was not checked | `ios/Offload/Offload/PrivacyInfo.xcprivacy:4-15`, `:22-36`; `Platform/DevLog.swift:183`, `:196` | Update per (b) for the variant that ships; check Apple's required-reason list for `attributesOfItem` |
| F8 | The export file is written to the temporary folder without file protection and stays until "delete everything" | `AppModel.swift:695-701`, `:552` | Write with `.completeFileProtection` and remove it when the share sheet closes |
| F9 | There is no "Hakkında" page to hold the text in (a1) (§73 decided it) | none in `ios/Offload` | Add it under Settings |
| F10 | The permission texts exist twice, in the catalog and as build settings | `ios/Offload/Offload.xcodeproj/project.pbxproj:325-326`, `:363-364`; `InfoPlist.xcstrings` | Change both with the new texts (strings audit, c) |
| F11 | VoiceOver reads a raw number on the deadline strip in Release, and English phones see Turkish area names | `Home/StripView.swift:211`; `Generated/Tokens.swift:104` via `Home/Row.swift:108`, `:124`, `Home/StripView.swift:328` | Strings audit (e) |
