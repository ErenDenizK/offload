# Strings audit, 2026-12-09 (ROUTE D4, D5)

A work order for the app session. Source: every key in
`ios/Offload/Offload/Localizable.xcstrings` (242 keys) and `ios/Offload/Offload/InfoPlist.xcstrings`
(3 keys), read against the Swift code in `ios/Offload`, `ios/OffloadKit` and `ios/OffloadCore`, the
VOICE and WHO YOU ARE sections of `ios/OffloadKit/Sources/OffloadKit/Prompts/agent_system.txt`,
`docs/research/header_voice.md`, `docs/design_brief.md` and decision log §69 to §77.

Rules applied: no exclamation marks, no praise, no lateness or debt words ("gecik", "kaçır", "overdue",
"late"), no "görev", no orders or coaching, no talk about itself as an AI, a passed date said once as a
plain fact, short everyday Turkish with "sen", and every sentence true to what the code does today.

How to apply: change the catalog values exactly as written below (Turkish is the source language,
English the second). Where a row says "code", the string alone cannot fix it; the code change is named.
Pop sentences have their own pass in `docs/texts/pop_sentences_2026-12-09.md`; privacy texts in
`docs/texts/privacy_and_store_2026-12-09.md`. Where this file and the pop file overlap, the pop file wins.

## Counts

| Check | Count |
|---|---|
| Keys missing a Turkish or English value | 0 |
| Keys marked needs review or stale in the catalog | 0 (every key is `translated`, every key is `extractionState: manual`, so Xcode can never mark one stale) |
| English values that need review (wrong or unidiomatic English, wrong plural) | 14 |
| Voice breaks (rule broken) | 10 |
| Truth breaks (the sentence says something the code does not do) | 7 |
| Keys never referenced in Swift | 0 strictly; 6 reachable only from dead code |
| Duplicate keys (same words, same role) | 9 pairs |
| Literals shown to the user that should be in the catalog | 2 sources (11 strings) plus 1 VoiceOver value |

## (a) Missing, needs review, stale

No key is missing a value in either language, and no key carries a `needs_review`, `new` or `stale`
state. Because every key is `manual`, staleness has to be checked by hand (this file). The English values
below are complete but wrong or unidiomatic; fix them as part of this order.

| Key | Current English | Problem | Proposed English |
|---|---|---|---|
| `settings.ortam` | Space | "Space" does not say what the row opens (the world picker) | Surroundings |
| `failure.openKey` | Open the key | a key is not opened; the button opens the key page | See the key |
| `failure.timeout` | The answer is taking long. I have what you said; I'll place it shortly. | "taking long" is not idiomatic (and see the Turkish voice break in b) | The answer is taking a while. I have what you said; I'll place it shortly. |
| `check.offline` | I can't connect right now; test again later. | "test again" is an order and differs from `check.other` | I can't connect right now; you can try again later. |
| `choice.tomorrow` | To tomorrow | not English | Tomorrow |
| `choice.whole` | The whole work… | "work" is not a count noun | The whole thing… |
| `say.lastHour %@` | Last hour %@. | not English (see the pop file) | Due at %@. |
| `band.done %@` | %@ hours done | wrong for a work counted in steps, and "1 hours" | %@ done (code: pass `Words.amount(done, unit)`; see the pop file) |
| `choice.hours %@` | %@ hours | "1 hours" (the rungs are ½, 1, 2) | plural variation: one "%@ hour", other "%@ hours" (code: pass the number as `%lld` or use `Words.amount`) |
| `choice.steps %@` | %@ steps | "1 steps" (the rungs are 1, 2, 4) | plural variation: one "%@ step", other "%@ steps" |
| `unit.steps %@` | %@ steps | "1 steps" | plural variation as `choice.steps` |
| `home.closedYesterday %@` | %@ things closed yesterday | "one things" (the count is spelled out) | see (b), the line is replaced |
| `overview.title %@` | %@ deadlines | "one deadlines" | plural variation: one "%@ deadline", other "%@ deadlines" (code: the spelled number cannot drive a plural; pass the Int and spell inside, or use digits) |
| `strip.all.count %@` | %@ deadlines | "one deadlines" | as `overview.title` |

Also: English apostrophes are mixed. The `say.*` keys use ’ and every other key uses '. Use ’ everywhere
(typographic, as iOS system text does).

## (b) Voice breaks and truth breaks

### Voice breaks

| Key | Rule broken | Current Turkish | Current English | Proposed Turkish | Proposed English |
|---|---|---|---|---|---|
| `failure.timeout` | lateness word "gecik" | Cevap gecikti. Söylediğin bende; birazdan yerleştiririm. | The answer is taking long. I have what you said; I'll place it shortly. | Cevap uzun sürüyor. Söylediğin bende; birazdan yerleştiririm. | The answer is taking a while. I have what you said; I'll place it shortly. |
| `stage.wait.line` | order ("dokun ya da yaz") | Dinlemeyi durdurdum. Mikrofona dokun ya da yaz. | I stopped listening. Tap the mic or type. | Dinlemeyi bıraktım. İstersen yeniden dinlerim, istersen yazabilirsin. | I stopped listening. I can listen again, or you can type. |
| `stage.wait.hint` | order ("bana dokun") | Kapatmak için bana dokun. | Tap me to close. | Bana dokununca kapanır. | Touching me closes this. |
| `settings.knows.note` | order ("unuttur"); also a truth break: no memory exists (`SettingsView.swift:204`) | Senden duyduklarım. Yanlış ya da eski olanı unuttur. | What I heard from you. Have me forget what is wrong or old. | Senden duyup aklımda tuttuklarım burada duracak. Şimdilik bir şey tutmuyorum. | What I keep from what you tell me will be here. For now I keep nothing. |
| `check.offline` | order ("sına") | Şu an bağlanamadım; sonra tekrar sına. | I can't connect right now; test again later. | Şu an bağlanamadım; sonra yeniden deneyebilirsin. | I can't connect right now; you can try again later. |
| `check.other` | order ("dene"), and a second verb for the same act | Şu an sınayamadım; sonra tekrar dene. | I couldn't test it right now; try again later. | Şu an sınayamadım; sonra yeniden deneyebilirsin. | I couldn't test it right now; you can try again later. |
| `past.none` | a verdict on him (nothing done this week) | Bu hafta kapanan bir şey yok. | Nothing closed this week. | Kapattıkların burada durur. | What you close rests here. |
| `home.closedYesterday %@` | a count and history ("Dün dört şey kapandı"); header_voice: "No count of things, ever" | Dün %@ şey kapandı | %@ things closed yesterday | Dün kapananlar burada. | Yesterday's closed things are here. |
| `settings.bot.note` | the bot talked about in the third person as a product, and a promise the code does not keep (the name is never sent to the agent: `SettingsView.swift:144`) | Ad isteğe bağlı. Bot kendi adını söylemez; sen “Pamuk, yarını planla” dersin. | The name is optional. The bot does not say its own name; you say “Pamuk, plan tomorrow”. | Ad vermek zorunda değilsin. Verirsen kendi adımı söylemem; sen “Pamuk, yarını planla” dersin. | You do not have to give me a name. If you do, I won't say it myself; you say “Pamuk, plan tomorrow”. (Ship only once the name reaches the agent; until then hide the name row.) |
| `say.lastHour %@` | "Son saat" reads as a countdown (pressure) | Son saat %@. | Last hour %@. | Teslim saati %@. | Due at %@. |

Checked and clean: no value contains "!", "görev", "kaçır", "overdue", "late" (other than "Later" as a
choice), praise words, or any mention of AI, a model or tools. "Claude anahtarı" names the service whose
key he pastes; that is a fact he needs, not the bot talking about itself.

### Truth breaks (the sentence is plain, but the code does something else)

| Key | What the code does | Proposed Turkish | Proposed English |
|---|---|---|---|
| `settings.data.note` | Not only "a sentence" leaves: every turn sends his words, the date, the recent conversation (up to ten minutes, 16 turns, same day) and, when his things changed, a view of up to 60 things with titles, days, times, deadlines, groups and works (`Conversation.swift:96-123`, `AgentView.swift:12-47`); notes go when the agent asks for one thing (`AgentView.swift:97`) | Her şey bu telefonda durur. Bir şey söylediğinde, onu yerine koymam için cümlen ve listenin o anki hâli Claude'a (Anthropic) gider. | Everything stays on this phone. When you say something, your sentence and how your list stands go to Claude (Anthropic) so I can put it in its place. |
| `settings.data.erase.sentence` | `AppModel.swift:543-570` removes the snapshot, the meter, evidence, request facts, the developer log, the export copy and the Claude key. It does not reset any setting (UserDefaults: bot name, how much it talks, notifications, speech language, sounds, haptics, world, fullness, engine, developer log switch). "Bildiklerim" does not exist. The key is removed but not named | Bu telefondaki her şey silinir: şeyler, günler, bekleyen sözlerin, Claude anahtarı ve bu ayarlar. Geri getiremem. Uygulama ilk günkü gibi açılır. | Everything on this phone is deleted: your things, days, words waiting to be placed, the Claude key and these settings. I cannot bring it back. The app opens as on the first day. (Code: reset every `SettingsKey`, `speechEngine`, `world`, `worldFullness`, `devLogEnabled` in `.erase`, as §75 already decided.) |
| `speech.downloading` | Shows "Türkçe" even when the speech language is English (`AppleSpeechEngine.swift:59`) | Konuşma tanıma bu telefona iniyor… | Speech recognition is downloading to this phone… |
| `speech.turkishUnsupported` | Thrown for any chosen language with no model (`AppleSpeechEngine.swift:71-74`) | Bu telefonda bu dil için konuşma tanıma yok. Şimdilik yazabilirsin. | This phone has no speech recognition for this language. You can type for now. |
| `settings.sound.note` | The recogniser runs in one locale (`AppleSpeechEngine.swift:59-70`); words of another language may be mis-heard. The agent reads mixed text well, so keep the promise small | Arada başka dilden kelimeler söylersen çoğunu anlarım. | If you say words from another language now and then, I understand most of them. |
| `settings.notify.note`, `settings.notify.ex1`, `settings.notify.ex2`, `settings.notify.ask`, `settings.notify.on`, `settings.notify.ex1.yes`, `settings.notify.ex2.yes`, `settings.notify.later`, `settings.notify.keep` | Nothing sends a notification (`SettingsView.swift:214`); §74 cuts "Sana sorabilirim" and its cards | Remove with the page; the reminder page's strings are in `ios/handoff_reminders_app_side.md` §2 | Remove |
| `settings.knows`, `settings.knows.none`, `settings.knows.empty`, `settings.knows.note` | No store of facts exists; §73 hides "Bildiklerim" until memory exists | Hide the row; keep the keys for later with the `settings.knows.note` text above | Hide |

## (c) System permission texts

Read as a stranger who sees only the iOS alert: does it say what, why, and is it true.

| Key | Current Turkish | Current English | Reading |
|---|---|---|---|
| `NSMicrophoneUsageDescription` | Söylediklerini yazıya çevirmek için mikrofonu kullanırım. Ses bu telefonda kalır. | I use the microphone to turn what you say into text. The audio stays on this phone. | True: the audio goes only into Apple's on-device `SpeechAnalyzer` and no audio file is ever written (no `AVAudioFile` or recorder anywhere). Plain. It says why (text) but not why text is wanted, and not that the mic is only on while he speaks. |
| `NSSpeechRecognitionUsageDescription` | Söylediklerini bu telefonda, cihazdaki konuşma tanımayla yazıya çevirmek için. | To turn what you say into text with on-device speech recognition on this phone. | A sentence fragment; "cihazdaki konuşma tanıma" is jargon; it does not say where the text then goes, which is the real privacy question. |
| `CFBundleDisplayName` | Offload | Offload | Fine. |

No other permission is used: no notifications yet (local notifications need no plist text; when §74 is
built the permission is asked in the bot's words in the app, then by the system alert), no location,
contacts, photos, calendar or tracking. `ITSAppUsesNonExemptEncryption = NO` is right (HTTPS only).

Final texts:

| Key | Turkish | English |
|---|---|---|
| `NSMicrophoneUsageDescription` | Söylediğini yazıya çevirmek için mikrofonu yalnızca sen konuşurken kullanırım. Ses kaydedilmez ve bu telefondan çıkmaz. | I use the microphone only while you speak, to turn what you say into text. The audio is not recorded and does not leave this phone. |
| `NSSpeechRecognitionUsageDescription` | Söylediğini bu telefonun kendi konuşma tanımasıyla yazıya çeviririm. Yazıya dönen cümlen, yerine konması için Claude'a (Anthropic) gider. | I turn what you say into text with this phone's own speech recognition. The written sentence then goes to Claude (Anthropic) so it can be put in its place. |

Code: the same Turkish strings are also hard-coded as `INFOPLIST_KEY_NSMicrophoneUsageDescription` and
`INFOPLIST_KEY_NSSpeechRecognitionUsageDescription` in `ios/Offload/Offload.xcodeproj/project.pbxproj`
lines 325, 326, 363 and 364. Change both places together, or the build settings and the catalog disagree.

## (d) One thing, one name

| Thing | Names in use (key: value) | Keep |
|---|---|---|
| Today's portion of a spread work | `choice.shareToday` "Bugüne pay koy", `detail.shareDone` "bugünkü pay bitti", `say.noShareToday` "payı", `say.nextShare` "Sıradaki pay"; but `say.shareClosed` "Bugünkü kısım kapandı". English: "share", "part", "time" | Turkish "pay" everywhere (`say.shareClosed` becomes "Bugünkü pay bitti."). English "part" everywhere: `detail.shareDone` "today's part done", `say.nextShare` "Next part %1$@, %2$@.", `say.shareClosed` "Today's part is done." `choice.shareToday` "Give it time today" and `say.shareToday` stay (they name the act, not the noun). |
| The button that closes a sheet | `settings.done` "Bitti"; `stage.done`, `picker.done` "Tamam" | "Tamam" / "Done". "Bitti" is the word for closing a thing (`choice.done`); on the settings bar it reads as if something were finished. Change `settings.done` to "Tamam". |
| The key | `settings.key.section` "Claude anahtarı", `settings.key.label` "Anahtar", `failure.openKey` "Anahtarı aç", failures "Anahtar" | "Claude anahtarı" for the page and the row, "anahtar" inside sentences. `failure.openKey` becomes "Anahtara bak" / "See the key". |
| Settings | `home.settings`, `settings.title` both "Ayarlar" | Keep the word; merge the keys (one key, `settings.title`). |
| The look of the app | `settings.ortam` "Ortam" / "Space"; code and docs say "world"; `world.stone` "Taş", `world.water` "Su" | Turkish "Ortam". English "Surroundings". |
| Testing the key | `settings.key.test` "Sına", `check.other` "sınayamadım", then "tekrar sına" / "tekrar dene" | "Sına" for the button and "sınayamadım" for the result; the advice after a failure is "yeniden deneyebilirsin" in both check keys (see b). |
| Reopen | `choice.restore` "Geri aç", `placed.restored` "Geri açtım", `say.reopen` "geri açayım"; but `effect.reopened` "%@ yeniden açılır" | "geri aç": `effect.reopened` becomes "%@ geri açılır" / "%@ reopens". |
| Letting go | `choice.drop` "Bırak" / "Let go", `placed.dropped` "Bıraktım." / "Let go.", `detail.dropped` "bıraktın" / "let go"; but `effect.dropped` "%@ bırakılır" / "%@ is dropped" | Turkish is consistent. English "let go": `effect.dropped` becomes "%@ is let go". |
| The deadline | Turkish "teslim" everywhere, but `say.deadlinePassed` "Teslim tarihi" beside `deadline.passed` "teslim günü" | "teslim günü" (see the pop file). English "due" in lines, "deadlines" as the plural label. `deadline.passed` "due date %@" stays. |
| A thing | "şey" in `placed.addedMany`, `home.closedYesterday`, `settings.data.erase.sentence`; English "things", but `header.overlap` "Two entries overlap" | "şey" / "thing". `header.overlap` English stays "entries": it is about fixed entries only, which is correct. |
| The bot | Settings speak in the bot's first person ("Bildiklerim", "Sorabilirim", "Senden duyduklarım") except `settings.bot.note` ("Bot kendi adını söylemez") and `settings.longpress` ("bota basılı tutarak") | First person everywhere the bot speaks; `settings.longpress` becomes "Buraya bana basılı tutarak da gelebilirsin." / "You can also come here by holding me." The row title `settings.bot` "Bot" stays (it is a label). |

## (e) Catalog against code

### Keys never referenced

Every one of the 242 keys is referenced somewhere in Swift. Six are reachable only through dead code:
`Words.facts(_:now:)` (`ios/Offload/Offload/Words.swift:184`) is never called, and with it
`Home.facts(_:now:)` and `Home.Fact` (`ios/OffloadKit/Sources/OffloadKit/Home.swift:147-175`). The pop
now uses `Home.sentence` and `Words.say`.

| Key | Reached only from | Action |
|---|---|---|
| `pop.at %@ %@` | `Words.facts` | delete with `Words.facts` |
| `pop.on %@` | `Words.facts` | delete |
| `pop.onPart %@ %@` | `Words.facts` | delete |
| `pop.undated` | `Words.facts` (same words as `say.undated`) | delete |
| `pop.weekly %@ %@` | `Words.facts` | delete |
| `pop.work %@ %@` | `Words.facts` | delete |

Debug only (shown in the developer page, never in a Release build): `settings.usage %@ %@`,
`settings.held %@`, `settings.developer`. Keep.

Duplicates (same words, same role; merge when touched): `home.settings` = `settings.title`;
`say.undated` = `pop.undated`; `choice.steps %@` = `unit.steps %@`; `row.note.done` = `detail.done`;
`row.note.dropped` = `detail.dropped`; `stage.done` = `picker.done`; `ask.leave` = `settings.notify.keep`;
`choice.later` = `settings.notify.later`; `band.today` = `when.today`.

### Literals that should be in the catalog

| File and line | Literal | Shown where | Fix |
|---|---|---|---|
| `ios/Offload/Offload/Generated/Tokens.swift:104` (`Tokens.areaName`) used at `Home/Row.swift:108`, `Home/Row.swift:124`, `Home/StripView.swift:328` | "Ev", "İş", "Kendim", "Okul", "Resmi işler", "Sosyal" | the area word on every home row and strip card | use `Words.area(_:)` (the `area.*` keys already exist with English); an English phone shows Turkish area names today. `Tokens.swift` is generated: change the call sites, not the generator. |
| `ios/Offload/Offload/Generated/Worlds.swift:329, 339, 349, 362, 372` | "Erik ve kayısı", "Lamba", "Mücevher", "Lagün", "Derin deniz" | the value of the "Ortam" row (`SettingsView.swift:98`) | add `world.stop.plum`, `world.stop.lamp`, `world.stop.jewel`, `world.stop.lagoon`, `world.stop.deep`: Turkish as now; English "Plum and apricot", "Lamp", "Jewel", "Lagoon", "Deep sea"; map in `World.stopName` (`Theme/WorldLook.swift:89`). |
| `ios/Offload/Offload/Home/StripView.swift:211` | `accessibilityValue` of a raw number | VoiceOver reads a bare number on the deadline strip in Release | guard with `#if DEBUG` like `Row.swift:88-93`, or give it words. |

Fine as literals: "Türkçe" and "English" (`SettingsView.swift:103`, `:243`, endonyms, never translated;
optionally add with `shouldTranslate: false`); "sk-ant-…" (`SettingsView.swift:182`, the key's shape);
"…" (`SettingsView.swift:193`); "·" and "+n" on the day line. The developer page literals
(`SettingsView.swift:513-608`, "Motor", "Ses ışığı", "Örneği kaldır" and the rest) are `#if DEBUG` only.

### Code faults found while reading the strings

| File and line | Fault | Fix |
|---|---|---|
| `ios/Offload/Offload/Words.swift:242` | `say.nextShare` gets `relativeDay`, which returns "Yarın" / "Tomorrow" capitalised, in the middle of a sentence: "Sıradaki pay Yarın, 2 saat." | pass `when.tomorrow` / `when.today` (lower case) for offsets 0 and 1 |
| `ios/Offload/Offload/Words.swift:237` (`say.holding`) | in English the day sits mid-sentence: "Holding it for Tomorrow." | lower-case day word in English, as above |
| `ios/Offload/Offload/Home/HomeData.swift:199` | `band.due` with no time leaves "Cuma  teslim" (two spaces) and "due Friday " | two keys, see the pop file |
| `ios/Offload/Offload/Pop/PopHost.swift:436` | `band.done` says "saati" / "hours" for a work counted in steps | pass `Words.amount(w.doneAmount, unit)` |
| `ios/Offload/Offload/Home/HomeData.swift:212` | `Words.spelled` uses `Locale.current`, the rest of the words use `Words.textLocale`: an English app on a Turkish-region phone says "dört deadlines" | use `Words.textLocale` |
| `ios/OffloadKit/Sources/OffloadKit/Home.swift:344-385` | doc comments quote old pop strings ("Kapanmıştı.", "Bırakmıştın.", "Hepsi mi bitti?", "İstersen geri açarım.") | update with the pop pass |
