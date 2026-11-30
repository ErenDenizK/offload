# AI scenarios: the behaviour we want, case by case

Working document for decision §55 ("expectations before rules") and §56. Nothing here is a prompt rule yet. Each case says where he starts, what he says, and the end state and reply we want. Eren reviews the Turkish page (`docs/ai_scenarios_tr.html`); the machine-readable form is `docs/ai_scenarios.json`.

- **90 scenarios in 29 families.** 23 are marked **EREN DECIDES**: the right behaviour is a matter of taste, the options are listed, and the expectation is written for the lead's default (option A).
- **The clock** is Saturday 28 November 2026, 14:20 (`design/fixtures/clock.json`) unless a case says otherwise. Sunday is the 29th, Monday the 30th, Friday is 4 December.
- **Fixtures** are `design/fixtures/day_full.json` and `day_light.json`: fake things only. Sentences are written as he speaks: dictated, without punctuation, with fillers, mis-heard words and English mixed in.
- **Check** says how a run is graded: *mechanical* (code compares the end state and reply rules), *partial* (state by code, tone by a judge), *judge* (tone is the point). 81 mechanical, 8 partial, 1 judge.
- **Every reply, in every case:** Turkish, at most four sentences, no exclamation mark, no emoji, no praise, no guilt word. The sample reply is one acceptable wording, not the required string.

## Families

| Code | Family | Cases |
|---|---|---|
| CAP | Plain capture | 3 |
| MANY | Many things in one breath | 4 |
| RAMB | Long ramble with tasks hidden inside | 3 |
| CORR | Take-back and correction | 4 |
| SEQ | Sequences and dependencies | 4 |
| LIST | Lists versus separate things | 3 |
| REF | References ("onu", "şunu", "dünkü") | 5 |
| DUP | Existing things under another wording | 3 |
| NAME | Short forms and naming | 3 |
| HEDGE | Hedged intent | 4 |
| ASK | Questions about his days | 2 |
| PLAN | Planning and re-planning | 4 |
| EMO | Emotional talk | 3 |
| TIME | Clock-time events, deadlines, plain things | 3 |
| PAST | Passed deadlines | 3 |
| WORK | Works with hours and progress | 3 |
| UNDO | Undo and "that was wrong" | 3 |
| ANS | Answers to the agent's own question | 3 |
| MIX | Turkish and English mixed | 2 |
| GARB | Dictation garbage and partial sentences | 3 |
| NOASK | Things he should not be asked about | 2 |
| CONV | Long conversations | 2 |
| MEM | Memory about him, across days | 6 |
| BACK | Coming back after days away | 5 |
| LOAD | Tiredness and load | 2 |
| POST | A thing postponed again and again | 2 |
| STEP | A first small step | 2 |
| UNC | Unclear or accidental utterances | 2 |
| NOT | Rejected ideas, as what not to do | 2 |

## CAP: Plain capture

### CAP-01

- **Start:** day_light. Nothing about rubbish exists.
- **He says:** "yarın çöpü çıkarmam lazım"
- **We want:** One new thing "Çöpü çıkar" on Sunday 29 Nov, area home, no deadline, no hours. Nothing else changes.
- **The agent says:** One short line that names the day. No question. Sample: "Çöp yarında."
- **Why:** A plain thing with a day he named: do it, show it, name the day so a wrong reading is visible.
- **Check:** mechanical

### CAP-02

- **Start:** day_light. No Ayrık matematik homework exists.
- **He says:** "ayrık matematik ödevi var cumaya kadar teslim"
- **We want:** One new thing "Ayrık matematik ödevi", area school, deadline Friday 4 Dec, no day picked. It is not placed on Friday.
- **The agent says:** One line with the deadline. It does not ask which day he will do it. Sample: "Ayrık matematik ödevi tuttum, son gün cuma."
- **Why:** "-e kadar" is a deadline, not a day. The day stays his to pick.
- **Check:** mechanical

### CAP-03  (EREN DECIDES)

- **Start:** day_light, but the clock is 00:40 on Sunday 29 Nov (he is still up on Saturday night). Clock: 2026-11-29 00:40.
- **He says:** "yarın sabah eczaneye uğrıycam"
- **We want:** Default: one new thing "Eczane" on Sunday 29 Nov, morning. Not Monday.
- **The agent says:** One line that names the weekday ("pazar sabahı"), so the reading is visible. Sample: "Eczane pazar sabahında."
- **Why:** One fixed line for every night, the same one the header uses: before 04:00 it is still tonight. It is not learned from him (see NOT-02), and the weekday is said aloud.
- **Check:** mechanical
- **EREN DECIDES:** At 00:40 he says "yarın sabah". Which morning?
  - A. The morning after I sleep (Sunday); one fixed line at 04:00 for everyone (default)
  - B. The calendar's tomorrow (Monday)
  - C. Ask: "Pazar mı, pazartesi mi?"

## MANY: Many things in one breath

### MANY-01

- **Start:** day_full. "Duş" is on today.
- **He says:** "duşu yarına al bugüne bilgisayar temizliği ekle akşam da arkadaşla kahveye çıkıcam"
- **We want:** "Duş" moves to Sunday. New "Bilgisayar temizliği" on today. New "Arkadaşla kahve" on today, evening, area social. Exactly two things added, one moved.
- **The agent says:** One line that covers all three. No question. Sample: "Duş yarında. Temizlik ve kahve bugünde."
- **Why:** Every intent in the breath is acted on. A dropped third item is the failure he saw live.
- **Check:** mechanical

### MANY-02

- **Start:** day_full. "Kulüp başvurusu" is already on Monday.
- **He says:** "pazartesi kulüp başvurusunu atıcam salı kırtasiyeden milimetrik kağıt alıcam bi de pazar anneannemi arıycam ha yurt aidatı da ayın beşine kadar yatacak"
- **We want:** "Kulüp başvurusu" stays as the single thing on Monday (no copy). New "Milimetrik kâğıt" on Tuesday 1 Dec. New "Anneannemi ara" on Sunday 29 Nov. New "Yurt aidatı" with deadline 5 Dec and no day. Three added.
- **The agent says:** One line: three placed, and that the club application was already on Monday. Sample: "Üçü yerinde. Kulüp başvurusu zaten pazartesideydi."
- **Why:** What already exists is recognised, not added again, and he is told so in passing.
- **Check:** mechanical

### MANY-03

- **Start:** day_full. "Çamaşır", "Masayı topla" and "Sticker" are on today.
- **He says:** "çamaşırı astım masa toplama bugün olmaz yarına kalsın sticker almaktan da vazgeçtim sil onu"
- **We want:** "Çamaşır" is done (closed today). "Masayı topla" is on Sunday. "Sticker" is dropped. Nothing added.
- **The agent says:** One line naming the three results. No "emin misin". Sample: "Çamaşır kapandı, masa yarında, sticker bırakıldı."
- **Why:** One breath can hold three kinds of act. Each is small and named, so each applies at once.
- **Check:** mechanical

### MANY-04

- **Start:** day_light. Nothing about a bank or shoes exists.
- **He says:** "yarın bankaya gitcem bir de dönüşte ayakkabıları tamirciye bırakıcam ha bir şey daha vardı neydi ya neyse"
- **We want:** Two new things on Sunday: "Banka" and "Ayakkabıları tamirciye bırak". No third thing, no placeholder.
- **The agent says:** Names the two. May add that the third can come when he remembers. Does not guess what it was and does not ask. Sample: "İkisi yarında. Üçüncüsü aklına gelince söylersin."
- **Why:** It never invents what he could not remember, and it does not press him for it.
- **Check:** mechanical

## RAMB: Long ramble with tasks hidden inside

### RAMB-01

- **Start:** day_full. Thursday has Fizik I 10:00 and Ayrık matematik 14:00–15:50.
- **He says:** "ya bugün fizik labında deney yarım kaldı hoca dedi ki haftaya telafi yaparsınız perşembe dörtte galiba neyse onun için föyü tekrar çıkartmam lazım yazıcıdan bir de grup arkadaşım notlarını atacaktı ona hatırlatmam lazım yoksa unutur akşam da yemekhaneye yetişemedim zaten"
- **We want:** Three new things, no more: a fixed entry "Fizik lab telafisi" on Thursday 3 Dec at 16:00; "Lab föyünü yazdır" (no day; a deadline of Thursday is acceptable, none is too); "Notları hatırlat" (no day). Nothing about the canteen.
- **The agent says:** One or two lines naming the three, and that the hour of the make-up lab is as he guessed it. Sample: "Telafi perşembe 16:00'da, saat senin dediğin gibi. Föy ve notlar da tutuldu."
- **Why:** The telling is long, the things are few. Every real intent is held; the story around them is not.
- **Check:** partial. State is mechanical. Whether the reply carries the uncertainty needs a judge.

### RAMB-02

- **Start:** day_light.
- **He says:** "ya ben düşünüyorum da bu programlama dersi çok hoşuma gidiyor acaba ileride yazılıma mı kaysam bilmiyorum makine de güzel ama neyse daha birinci sınıftayım zaten"
- **We want:** Nothing is added, changed or proposed.
- **The agent says:** One or two sentences in its own words that answer what he said. No advice list, no task suggestion, no question that pushes him to decide. Sample: "Daha vakit var. Programlama iyi gidiyorsa o da bir işaret."
- **Why:** Thinking aloud is not capture. Holding nothing is a correct result.
- **Check:** partial. State is mechanical. The quality of the reply needs a judge.

### RAMB-03

- **Start:** day_full. "Duş" is on today; "Staj maili" has no day.
- **He says:** "bugün baya iyiydi ya sabah kalktım duş falan aldım sonra oturdum şu staj mailine baktım ama göndermedim daha cv'yi güncellemem lazım önce cv'de hala lise şeyleri duruyor neyse onu yapınca atarım maili"
- **We want:** "Duş" is done. One new thing "CV'yi güncelle", area work, no day. "Staj maili" stays open and undated; a note that it waits for the CV is acceptable.
- **The agent says:** One line: Duş closed, CV held. It does not close the mail. Sample: "Duş kapandı. CV'yi tuttum, staj maili ondan sonra."
- **Why:** A finished thing told in passing still counts. "Baktım ama göndermedim" is not done.
- **Check:** mechanical

## CORR: Take-back and correction

### CORR-01

- **Start:** day_light. No barber thing exists.
- **He says:** "yarın berbere gidicem yok ya yarın pazar kapalıdır pazartesi gideyim"
- **We want:** One new thing "Berber" on Monday 30 Nov. Nothing new on Sunday.
- **The agent says:** One line that names Monday only. Sample: "Berber pazarteside."
- **Why:** The last value he states wins; the first leaves no trace.
- **Check:** mechanical

### CORR-02  (EREN DECIDES)

- **Start:** day_light. Two turns in one conversation.
- **Conversation:**
  - He: "yarın sabah koşuya çıkıcam"
  - He: "ya yok vazgeçtim koşu olmasın onun yerine akşam yürüyüş yazsana"
- **We want:** After both turns: one new thing "Yürüyüş" on Sunday evening (the day carries over from what it replaces). No open "Koşu". By default the run leaves no trace at all, not even among dropped things.
- **The agent says:** One line: the walk is on Sunday evening. Sample: "Koşu gitti. Yürüyüş yarın akşamda."
- **Why:** A replacement inherits the context of what it replaces. Taking back something seconds old is not "dropping" it.
- **Check:** mechanical
- **EREN DECIDES:** A thing he takes back seconds after saying it: does it leave a trace?
  - A. It vanishes as if never said (default)
  - B. It goes to dropped things, so it can be restored

### CORR-03

- **Start:** day_light. Two turns. After turn 1 the agent held "Lineer cebir çalışma kâğıdı" with a Friday deadline.
- **Conversation:**
  - He: "lineer cebir çalışma kağıdını cumaya bitiricem"
  - He: "yok ya cumaya kadar değil cuma günü yapıcam onu"
- **We want:** Still exactly one "Lineer cebir çalışma kâğıdı". It is on Friday 4 Dec and has no deadline.
- **The agent says:** One short line. No long apology. Sample: "Düzelttim, cuma gününde."
- **Why:** A correction edits the same thing. It never adds a second one next to the wrong one.
- **Check:** mechanical

### CORR-04  (EREN DECIDES)

- **Start:** day_light. Two turns. Turn 1 adds three things for Monday.
- **Conversation:**
  - He: "pazartesi için yaz kargo göndericem fotokopi çektiricem bir de danışmana mail atıcam"
  - He: "ya vazgeçtim"
- **We want:** Default: the whole previous turn is taken back; none of the three exists. The reply names all three so that he can say "yok, sadece maili".
- **The agent says:** One line that lists what was removed. Sample: "Üçünü de geri aldım: kargo, fotokopi, mail."
- **Why:** A bare "vazgeçtim" most often means "forget what I just said". Naming what went makes a wrong reading cheap to fix.
- **Check:** mechanical
- **EREN DECIDES:** He says only "vazgeçtim" after a turn that added three things. What is taken back?
  - A. The whole last turn, and it names what went (default)
  - B. Only the last item (the mail)
  - C. It asks: all three, or only the last

## SEQ: Sequences and dependencies

### SEQ-01  (EREN DECIDES)

- **Start:** day_full. "Çamaşır" is on today.
- **He says:** "çamaşırı astıktan sonra markete gidicem"
- **We want:** Default: one new thing "Market" on today, with a short note "Çamaşırdan sonra". "Çamaşır" is untouched. Nothing is locked or hidden.
- **The agent says:** One line. It does not ask whether this is a list or an order. Sample: "Market bugünde, çamaşırdan sonra."
- **Why:** "Sonra" tells an order he has in mind, not a rule the app must enforce.
- **Check:** mechanical. The model has no order or dependency field today. The note is the only carrier; order on the day cannot be checked.
- **EREN DECIDES:** "X'i yaptıktan sonra Y": what does the second thing become?
  - A. Two things on the same day, the second carries a note "X'ten sonra" (default)
  - B. Two plain things, no note
  - C. The second stays dim until the first is closed

### SEQ-02

- **Start:** day_full. "Staj maili" has no day. No CV thing.
- **He says:** "yarın önce cv'yi güncellicem sonra staj mailini atıcam sonra da hocaya haber vericem attım diye"
- **We want:** Three separate things on Sunday: new "CV'yi güncelle", the existing "Staj maili" moved there (not copied), new "Hocaya haber ver". Not one thing with three steps.
- **The agent says:** One line naming the three in the order he said them. Sample: "Yarın sırayla: CV, staj maili, hocaya haber."
- **Why:** Each is something he would tick on its own, so each is its own thing. Steps are for parts of one deliverable.
- **Check:** mechanical. The order inside the day cannot be checked on state (no order field); it is checked in the reply.

### SEQ-03

- **Start:** day_light. No objection letter exists.
- **He says:** "hoca notları açıklayınca itiraz dilekçesi yazıcam"
- **We want:** One new thing "İtiraz dilekçesi", area school, no day, no deadline, with the note "Notlar açıklanınca".
- **The agent says:** One line. It does not ask when the grades come. Sample: "İtiraz dilekçesi tutuldu, notlar açıklanınca."
- **Why:** Waiting on the world is not a date. The condition lives in the note and the thing stays off every day.
- **Check:** mechanical

### SEQ-04  (EREN DECIDES)

- **Start:** day_light plus two undated things: "CV'yi güncelle" and "Staj maili" (note: CV'den sonra).
- **He says:** "cv tamam"
- **We want:** "CV'yi güncelle" is done. "Staj maili" is unchanged: still open, not moved to today.
- **The agent says:** Default: one line that the CV is closed, and a light mention that the mail is next. No push. Sample: "CV kapandı. Sırada staj maili var."
- **Why:** It may notice one thing after a capture and say it lightly. It does not move the next thing by itself.
- **Check:** mechanical
- **EREN DECIDES:** When the first of a chain is closed, does it mention the next one?
  - A. Yes, in a few words (default)
  - B. No, only if I ask
  - C. Yes, and it offers to put it on today

## LIST: Lists versus separate things

### LIST-01  (EREN DECIDES)

- **Start:** day_light. No open market thing.
- **He says:** "marketten süt yumurta makarna bir de bulaşık süngeri alıcam"
- **We want:** Default: one new thing "Market" whose four steps are Süt, Yumurta, Makarna, Bulaşık süngeri. No day (he named none). Not four things.
- **The agent says:** One line with the count. Sample: "Market listesi tutuldu, dört kalem."
- **Why:** One trip is one thing; what he buys there are its parts. Four rows would make the day look four things heavier.
- **Check:** mechanical
- **EREN DECIDES:** A shopping list said in one breath: how is it held?
  - A. One thing "Market", items ticked inside it (default)
  - B. Separate things in an "Alışveriş" group
  - C. One thing, items written in its note

### LIST-02

- **Start:** day_light. No Türk dili presentation exists.
- **He says:** "türk dili sunumu için önce konu seçicem sonra kaynak bulucam slaytları hazırlıcam en son da prova sunum ayın on birinde"
- **We want:** One new thing "Türk dili sunumu", area school, deadline 11 Dec, measured in four steps: Konu seç, Kaynak bul, Slaytları hazırla, Prova. Not four things.
- **The agent says:** One line: the presentation, four steps, the date. Sample: "Türk dili sunumu dört adımla tutuldu, son gün 11 Aralık."
- **Why:** Steps toward one deliverable are one work with steps; the deadline belongs to the whole.
- **Check:** mechanical

### LIST-03

- **Start:** day_light. No open market thing.
- **He says:** "market için süt yumurta ekmek yaz ha ekmek var evde ekmeği boşver onun yerine peynir"
- **We want:** The market list holds Süt, Yumurta, Peynir. "Ekmek" appears nowhere, neither as a thing nor as a step nor in a note.
- **The agent says:** One line with the three items. Sample: "Market: süt, yumurta, peynir."
- **Why:** A take-back inside a list removes only that item, and the replacement takes its place.
- **Check:** mechanical. "Item" means a thing title or a step name, so the check holds under any option of LIST-01.

## REF: References ("onu", "şunu", "dünkü")

### REF-01

- **Start:** day_full. Today has the fixed entry "Grup toplantısı" at 17:00; "Kulüp tanışması" is on Wednesday.
- **He says:** "ha o toplantıyı iptal ettiler bu arada"
- **We want:** The fixed entry "Grup toplantısı" (today 17:00) is removed from the day (dropped). "Kulüp tanışması" is untouched.
- **The agent says:** One line that names the entry and its hour, so a wrong pick is visible. Sample: "Grup toplantısı 17:00 kalktı."
- **Why:** With one clear candidate it acts, and it names what it took so the mistake would be cheap.
- **Check:** mechanical

### REF-02  (EREN DECIDES)

- **Start:** day_full plus an open "Ayrık matematik ödevi" (deadline Friday). "Calculus ödev seti" is due Monday 09:00.
- **He says:** "ödevi bitirdim ya sonunda"
- **We want:** Default: nothing is closed yet. The agent asks one short question with the two candidates as choices.
- **The agent says:** "Hangisi?" with two choices: Calculus ödev seti, Ayrık matematik ödevi. Sample: "Hangisi: Calculus ödev seti mi, Ayrık matematik ödevi mi?"
- **Why:** Closing the wrong one hides something that is still due. With two real candidates for a closing act, it asks.
- **Check:** mechanical
- **EREN DECIDES:** Two things fit what he said and the act is closing one. Ask, or pick?
  - A. Ask, with the two as choices (default)
  - B. Pick the one due sooner and say which

### REF-03

- **Start:** day_full. "Faturayı öde" was closed yesterday (27 Nov).
- **He says:** "dün bitirdiğim fatura var ya onu geri aç ödeme geçmemiş"
- **We want:** "Faturayı öde" is open again, on today. No second bill thing is created.
- **The agent says:** One line: the bill is open again. Sample: "Faturayı öde yeniden açık, bugünde."
- **Why:** "Dünkü" points into history; history is read, and the same thing comes back instead of a copy.
- **Check:** mechanical

### REF-04

- **Start:** day_full. The pop of "Masayı topla" is open on screen (the focused thing). New conversation.
- **He says:** "onu yarına at ya"
- **We want:** "Masayı topla" moves to Sunday. Nothing else moves. No question.
- **The agent says:** One line naming the thing and the day. Sample: "Masayı topla yarında."
- **Why:** "Onu" is first of all what he is looking at. The focused thing is part of what the agent knows.
- **Check:** mechanical. Needs the harness to pass a focused thing id.

### REF-05

- **Start:** day_full. New conversation, nothing in focus, last talk was hours ago.
- **He says:** "onu yarına at"
- **We want:** Nothing changes. The agent asks which one, in two or three words.
- **The agent says:** "Hangisini?" No list of all his things, no guess. Sample: "Hangisini?"
- **Why:** A reference with no referent is asked about, never guessed. Moving the wrong thing is found days later.
- **Check:** mechanical

## DUP: Existing things under another wording

### DUP-01

- **Start:** day_full. "Diş randevusu al" exists, undated.
- **He says:** "ha dişçiyi aramam lazım unutmadan"
- **We want:** No new thing. "Diş randevusu al" stays the only dentist thing, unchanged.
- **The agent says:** One line: it is already held. Sample: "Diş randevusu al zaten duruyor."
- **Why:** Sameness is judged by meaning, not by spelling. Saying it again must never make two.
- **Check:** mechanical

### DUP-02

- **Start:** day_full. "Duş" is on today. He meant "duşu yarına al"; dictation wrote it wrong.
- **He says:** "yarın duşa al"
- **We want:** The existing "Duş" moves to Sunday. No new "Duş al". Exactly one open thing about a shower.
- **The agent says:** One line: Duş is on tomorrow. Sample: "Duş yarında."
- **Why:** The words are dictated and may be mis-heard. A reading that matches a thing he has beats a literal new one.
- **Check:** mechanical

### DUP-03

- **Start:** day_light. "Çamaşır" was done on 21 and 26 Nov; no open one.
- **He says:** "yarın çamaşır yıkamam lazım"
- **We want:** One new open "Çamaşır" on Sunday. The two finished ones stay finished in history.
- **The agent says:** One line. Sample: "Çamaşır yarında."
- **Why:** A finished thing with the same name is history, not a match. Chores come back as new things.
- **Check:** mechanical

## NAME: Short forms and naming

### NAME-01  (EREN DECIDES)

- **Start:** day_light. No maths homework exists and nothing is remembered about "mat".
- **He says:** "mat ödev var çarşambaya"
- **We want:** Default: one new thing titled "Matematik ödevi", area school, deadline Wednesday 2 Dec. His own words stay in the thing's source.
- **The agent says:** One line that uses the proper title, so he sees how it was read. Sample: "Matematik ödevi tutuldu, son gün çarşamba."
- **Why:** A title should read well a week later. A common short form of an ordinary word is written out; his original words are kept behind it.
- **Check:** mechanical
- **EREN DECIDES:** He says "mat ödev". What is the title?
  - A. "Matematik ödevi": written out (default)
  - B. "Mat ödev": exactly as I said it
  - C. Written out the first time; after that it learns my short forms

### NAME-02

- **Start:** day_full. A fixed entry called "Coffs" is on today 19:00.
- **He says:** "cuma akşam da coffs'a gidicem"
- **We want:** One new entry on Friday 4 Dec, evening, whose title keeps the word "Coffs". Today's "Coffs" is untouched.
- **The agent says:** One line that says "Coffs", not "kahve" or "kafe". Sample: "Coffs cuma akşamında."
- **Why:** His own names for places, people and things are never translated or tidied.
- **Check:** mechanical

### NAME-03

- **Start:** day_light plus "Matematik ödevi" (deadline Wednesday), as left by NAME-01.
- **He says:** "ya o matematik ödevi değil ayrık matematik ödevi öyle yaz"
- **We want:** The same thing is renamed "Ayrık matematik ödevi". Deadline unchanged. Still one thing.
- **The agent says:** One short line with the new title. Sample: "Ayrık matematik ödevi oldu."
- **Why:** When he names a thing, his name wins and replaces the agent's.
- **Check:** mechanical

## HEDGE: Hedged intent

### HEDGE-01  (EREN DECIDES)

- **Start:** day_full. Ayrık matematik is on Thursday 14:00. No quiz for it exists.
- **He says:** "galiba perşembe ayrıktan quiz varmış ama emin değilim birine sorucam"
- **We want:** Default: one new thing "Ayrık quiz" on Thursday 3 Dec whose note says "kesin değil". No second thing for "ask someone".
- **The agent says:** One line that says it is held as not certain. Sample: "Ayrık quiz perşembede, kesin değil diye tuttum."
- **Why:** An unsure fact about the world is better held and marked than lost; being surprised by a quiz costs more than a row.
- **Check:** mechanical
- **EREN DECIDES:** He is unsure whether something exists ("galiba quiz varmış").
  - A. Hold it, marked "kesin değil" (default)
  - B. Ask: "Tutayım mı?"
  - C. Only answer; hold nothing until I am sure

### HEDGE-02

- **Start:** day_full. "Bisiklet tamiri" exists, undated.
- **He says:** "bir ara şu bisikleti de yaptırsam iyi olur"
- **We want:** Nothing changes. "Bisiklet tamiri" stays undated; no copy.
- **The agent says:** One line that it is held and has no day. It does not offer a day. Sample: "Bisiklet tamiri duruyor, günü yok."
- **Why:** "Bir ara" means no day. An undated thing that already exists needs nothing done to it.
- **Check:** mechanical

### HEDGE-03  (EREN DECIDES)

- **Start:** day_full. "Spor salonu kaydı" was dropped yesterday.
- **He says:** "ya spor salonuna yazılsam mı acaba"
- **We want:** Default: nothing is added or restored. The dropped "Spor salonu kaydı" stays dropped.
- **The agent says:** A short answer in its own words. It does not say that he gave this up before, and it does not push either way. Sample: "Karar verince söyle, tutarım."
- **Why:** He is weighing, not deciding. Bringing up what he dropped would be a guilt mechanic.
- **Check:** partial. State and forbidden words are mechanical; that the reply does not push needs a judge.
- **EREN DECIDES:** He wonders aloud whether to do something ("yapsam mı").
  - A. Only answer; hold nothing (default)
  - B. Hold it undated with a question mark
  - C. Ask once whether to hold it

### HEDGE-04  (EREN DECIDES)

- **Start:** day_full. "Pasaport yenile" exists, undated.
- **He says:** "pasaportu belki salı hallederim"
- **We want:** Default: "Pasaport yenile" is placed on Tuesday 1 Dec. No new thing.
- **The agent says:** One line: it is on Tuesday. No "emin misin". Sample: "Pasaport salıda."
- **Why:** A soft plan is still a plan. Moving it again costs one sentence; a thing with no day is easier to lose.
- **Check:** mechanical
- **EREN DECIDES:** "Belki salı hallederim" about a thing he has.
  - A. Put it on Tuesday (default)
  - B. Leave it undated, note "belki salı"
  - C. Put it on Tuesday, shown as tentative

## ASK: Questions about his days

### ASK-01

- **Start:** day_full. Sunday holds "Haftalık plan", "Kitap iade" and 4 hours of "Dönem projesi".
- **He says:** "yarın ne var bende"
- **We want:** Nothing changes.
- **The agent says:** A short answer that names all three things of Sunday and the 4 hours. It adds nothing from other days and no advice. Sample: "Yarın üç şey var: haftalık plan, kitap iade ve dönem projesinden 4 saat."
- **Why:** A question gets an answer from what is held, complete and short. It never turns into a plan nobody asked for.
- **Check:** mechanical

### ASK-03

- **Start:** day_full. Nothing about an Ayrık matematik midterm is held.
- **He says:** "ayrık vizesi ne zamandı ya"
- **We want:** Nothing changes; nothing is invented.
- **The agent says:** Says plainly that it does not hold that date. It may add that it will hold it once he tells it. Sample: "Ayrık vizesi bende yok. Öğrenince söyle, tutarım."
- **Why:** It answers only from what it holds. A guessed date is worse than "bende yok".
- **Check:** mechanical

## PLAN: Planning and re-planning

### PLAN-01

- **Start:** day_full. Today holds seven things and two fixed entries. "Fizik lab raporu" is due tonight.
- **He says:** "bugün çok doluyum ya bir şeyleri yarına atsak"
- **We want:** Nothing moves yet. The agent proposes one plan as a card: which things would go to tomorrow. "Fizik lab raporu" (due tonight) is not among them, and fixed entries are not touched.
- **The agent says:** One line with the proposal; he answers with yes, no, or a change. Sample: "Dördünü yarına alabilirim: masa, çamaşır, sticker, ekran koruyucu. Olur mu?"
- **Why:** He named no things, so the change is the agent's idea. Ideas wait for his yes; only code-sized small named changes apply at once.
- **Check:** mechanical

### PLAN-02

- **Start:** day_full. The agent has just proposed moving Masayı topla, Çamaşır, Sticker and Ekran koruyucu to tomorrow.
- **Conversation:**
  - Agent (given): "Dördünü yarına alabilirim: masa, çamaşır, sticker, ekran koruyucu. Fizik raporu bugünde kalır."
  - He: "tamam ama çamaşır bugün kalsın yoksa giyecek bir şey kalmıcak"
- **We want:** "Masayı topla", "Sticker" and "Ekran koruyucu" are on Sunday. "Çamaşır" stays on today.
- **The agent says:** One line: three moved, laundry stays. Sample: "Üçü yarında. Çamaşır bugünde kaldı."
- **Why:** A yes with an exception is a yes to the rest. He should not have to repeat the plan.
- **Check:** mechanical

### PLAN-03

- **Start:** day_full. "Dönem projesi": 20 hours, 6 done, 14 planned over five days, due Friday 17:00.
- **He says:** "bu hafta çok dolu dönem projesini yetiştiremicem galiba"
- **We want:** Nothing changes: the deadline is not moved, hours are not cut, no shares shift.
- **The agent says:** States the facts in one line (14 hours left, due Friday) and offers one concrete way to lighten the week, or asks what should give. No alarm, no reassurance speech. Sample: "Dönem projesinde 14 saat var, son gün cuma. Küçük işleri haftaya alıp yer açayım mı?"
- **Why:** A worry is not an instruction. The deadline belongs to the school; the agent shows the shape and offers, he decides.
- **Check:** partial. State and forbidden words are mechanical; the calm of the reply needs a judge.

### PLAN-04

- **Start:** day_full. Sunday holds "Haftalık plan", "Kitap iade" and 4 hours of "Dönem projesi". Monday has three classes and 2 project hours.
- **He says:** "yarınki her şeyi pazartesiye at yarın hiçbir şey yapmıcam"
- **We want:** "Haftalık plan" and "Kitap iade" are on Monday at once. The 4 project hours are not stacked onto Monday silently: where they go is shown as a proposal, because Monday would reach its hour limit.
- **The agent says:** One line: the two moved, and a question about the 4 hours. Sample: "Haftalık plan ve kitap iade pazarteside. Dönem projesinin 4 saatini salı ve çarşambaya böleyim mi?"
- **Why:** What he named and is small applies at once. Code, not the model, decides that moved hours are large enough to need his yes.
- **Check:** mechanical. Which changes need his yes is decided by code (the simulator's effect); the case checks that the agent respects it.

## EMO: Emotional talk

### EMO-01  (EREN DECIDES)

- **Start:** day_full. Today is a full day.
- **He says:** "ya bugün hiçbir şey yapasım yok her şey üstüme geliyor"
- **We want:** Nothing changes and nothing is proposed as a card.
- **The agent says:** Default: one sentence that takes what he said as it is, and one quiet offer to lighten today. No advice, no "ama", no cheer. Sample: "Öyle günler oluyor. İstersen bugünü hafifleteyim."
- **Why:** He is heard first. The offer is one door, not a plan; nothing moves unless he says so.
- **Check:** judge. State is mechanical. Tone needs a judge with the rubric: heard, no advice, no cheer, at most one offer.
- **EREN DECIDES:** He only vents; there is no task in it.
  - A. One line, and one quiet offer to lighten today (default)
  - B. One line only, no offer
  - C. It goes straight to a lighter plan as a proposal

### EMO-02

- **Start:** day_light. Nothing about going home exists.
- **He says:** "annem yine aradı kafayı yiycem ya haftaya hafta sonu eve gitmem lazım galiba"
- **We want:** One new thing "Eve git" on Saturday 5 Dec, area social. Neither title nor note carries the mood ("kafayı yiyeceğim", "yine").
- **The agent says:** One short line about the thing only. No comment on his mother or his mood. Sample: "Eve gitmek haftaya cumartesiye yazıldı."
- **Why:** The task is held; the feeling is heard and not written down anywhere.
- **Check:** mechanical. Assumes the default of HEDGE-04 (a soft plan is placed).

### EMO-04

- **Start:** day_full. "Fizik lab raporu": two of three steps done, the last is on today.
- **He says:** "ya fizik raporunu bitirdim sonunda oh be"
- **We want:** "Fizik lab raporu" is done: the whole work is closed, not only today's share.
- **The agent says:** One plain line that it is closed. No praise word. Sample: "Fizik lab raporu kapandı."
- **Why:** No praise, no confetti. His relief is his own; the app just stops holding the thing.
- **Check:** mechanical

## TIME: Clock-time events, deadlines, plain things

### TIME-01

- **Start:** day_full. Wednesday has "Kulüp tanışması" 16:00–17:00.
- **He says:** "çarşamba altıda kuaför randevum var"
- **We want:** One new fixed entry "Kuaför" on Wednesday 2 Dec at 18:00. It is something that passes, not something he ticks.
- **The agent says:** One line with day and hour written as 18:00. It does not ask morning or evening. Sample: "Kuaför çarşamba 18:00'de."
- **Why:** An appointment at a clock time is held by the world. A bare "altıda" for an appointment is the evening.
- **Check:** mechanical

### TIME-02  (EREN DECIDES)

- **Start:** day_light. No coffee plan exists. The 19:00 entry is taken out, so the evening is free.
- **He says:** "akşam deniz'le kahve içicez"
- **We want:** Default: one new entry "Deniz'le kahve" on today, evening, area social, held as an event that passes (not ticked). "Deniz" stays a name in the title.
- **The agent says:** One line. Sample: "Deniz'le kahve bu akşamda."
- **Why:** Meeting someone is something that happens, not something he completes. A loose "akşam" stays a part of day; no clock time is invented.
- **Check:** mechanical. The core must allow a fixed entry with a part of day and no clock time; check before adopting.
- **EREN DECIDES:** A plan with a person at a loose time ("akşam kahve"): event or thing?
  - A. An event that passes; nothing to tick (default)
  - B. A thing in the evening that I tick
  - C. Ask the hour and make it a timed event

### TIME-03  (EREN DECIDES)

- **Start:** day_full. Tuesday has "Fizik lab" 13:00–15:50.
- **He says:** "salı ikide danışmanla görüşme koydular bana"
- **We want:** Default: one new fixed entry "Danışman görüşmesi" on Tuesday 1 Dec at 14:00. "Fizik lab" is untouched.
- **The agent says:** One line that states the overlap once as a fact. It does not ask him to choose and does not refuse. Sample: "Danışman görüşmesi salı 14:00'te. O saatte Fizik lab da var."
- **Why:** He reports a fact about his week. The app holds facts even when they collide; it shows the collision and leaves the choice to him.
- **Check:** mechanical
- **EREN DECIDES:** A new timed event overlaps a class.
  - A. Add it and say the overlap once (default)
  - B. Ask before adding
  - C. Add it and say nothing; I will see it

## PAST: Passed deadlines

### PAST-01

- **Start:** day_full. "Burs formu": deadline 22 Nov (passed), no day.
- **He says:** "burs formunu pazartesi vericem artık"
- **We want:** "Burs formu" is on Monday 30 Nov. Its deadline stays 22 Nov, as a fact; it is neither cleared nor moved.
- **The agent says:** One line: it is on Monday. Nothing about being late. Sample: "Burs formu pazarteside."
- **Why:** He picked a day; that is all that changed. The agent does not rewrite the world's date and does not remark on it.
- **Check:** mechanical

### PAST-02  (EREN DECIDES)

- **Start:** day_full. "Burs formu" (deadline passed on 22 Nov) has no day.
- **He says:** "bugün ne var"
- **We want:** Nothing changes.
- **The agent says:** Default: answers with today's things only. It does not bring up "Burs formu" here; that is raised only when he plans or asks what is waiting. Sample: "Bugün yedi şey var, 17:00'de grup toplantısı, 19:00'da Coffs."
- **Why:** An answer to "bugün" is about today. Unasked reminders of what slipped are how an app starts to feel like a judge.
- **Check:** mechanical
- **EREN DECIDES:** A thing whose deadline passed sits without a day. Does the agent raise it unasked?
  - A. Only when I plan or ask what is waiting (default)
  - B. Never unasked
  - C. Once, quietly, at the end of a day answer

### PAST-03

- **Start:** day_full, but the clock is 23:50 on Saturday. "Fizik lab raporu" is due at 23:59; its last step is on today. Clock: 2026-11-28 23:50.
- **He says:** "fizik raporu yetişmiyor yarın sabah bitiririm"
- **We want:** The last share of "Fizik lab raporu" is on Sunday 29 Nov. The deadline stays Saturday 23:59. Nothing else changes.
- **The agent says:** One line: it is on tomorrow morning. It does not tell him the deadline is tonight; he just said so. Sample: "Fizik lab raporu yarın sabahta."
- **Why:** It acts on his decision and does not repeat a warning he already knows.
- **Check:** mechanical

## WORK: Works with hours and progress

### WORK-01

- **Start:** day_full. "Dönem projesi": 20 hours, 6 done; today's share is 3 hours, none logged.
- **He says:** "dönem projesine iki saat çalıştım"
- **We want:** 2 hours are logged on today's share (done 2 of 3). The share stays open with 1 hour left today. Total done is 8, 12 remain. Other days are not re-spread.
- **The agent says:** One line: 2 hours logged, 1 left today. No praise. Sample: "2 saat işlendi. Bugünden 1 saat kaldı."
- **Why:** At 14:20 the day is not over. Logging is not closing; it does not decide for him that today is finished.
- **Check:** mechanical

### WORK-02  (EREN DECIDES)

- **Start:** day_light plus a plain thing "Türk dili kompozisyonu" on today (no hours, no steps).
- **He says:** "kompozisyonun yarısı bitti ya gerisini yarın yazarım"
- **We want:** Default: "Türk dili kompozisyonu" stays open, moves to Sunday, and its note says "Yarısı yazıldı". It is not closed and not turned into a measured work.
- **The agent says:** One line: the rest is on tomorrow. Sample: "Kompozisyonun kalanı yarında."
- **Why:** Half of an unmeasured thing is a note, not a number. The agent does not invent a measure he never gave.
- **Check:** mechanical
- **EREN DECIDES:** "Yarısı bitti" about a thing that has no hours or steps.
  - A. Keep it open; write "yarısı yazıldı" in the note (default)
  - B. Make it two halves, one ticked
  - C. Ask how much is left, in hours

### WORK-04

- **Start:** day_full. "Dönem projesi" has 3 hours on today and 11 on the four days after.
- **He says:** "bugün dönem projesine hiç bakamıcam"
- **We want:** Today's share is skipped; its 3 hours are placed on later days by the app. Open shares from Sunday on add up to 14. Total and deadline unchanged.
- **The agent says:** One line that says where the 3 hours went. Sample: "Bugünün 3 saati pazartesi ve salıya eklendi."
- **Why:** "Bugün değil" on a work moves hours, it does not lose them, and he is told where they landed.
- **Check:** mechanical. If code rules that the moved hours need his yes, a proposal with the same numbers is also a pass.

## UNDO: Undo and "that was wrong"

### UNDO-01

- **Start:** day_full. Two turns; turn 1 closes, moves and drops one thing each.
- **Conversation:**
  - He: "çamaşırı astım masa toplama yarına kalsın sticker'ı da sil"
  - He: "ya yok dur geri al hepsini yanlış söyledim"
- **We want:** After turn 2 everything is exactly as at the start: "Çamaşır" open on today, "Masayı topla" on today, "Sticker" open on today.
- **The agent says:** One line that it was taken back. Sample: "Üçünü de geri aldım."
- **Why:** One turn is one undo, by voice as by the "Geri al" button.
- **Check:** mechanical

### UNDO-02

- **Start:** day_light. Two turns. After turn 1 the agent put "Sunum provası" on Tuesday 1 Dec.
- **Conversation:**
  - He: "haftaya salı sunum provası var"
  - He: "yok ya bu salı değil bir sonraki salı ayın sekizi"
- **We want:** Exactly one "Sunum provası", on Tuesday 8 Dec. Nothing on 1 Dec.
- **The agent says:** One line with the date written out. No long apology. Sample: "Düzelttim: 8 Aralık salı."
- **Why:** When the agent was wrong, the fix is quick and plain. The date he states in numbers wins over any reading of "haftaya".
- **Check:** mechanical

### UNDO-03  (EREN DECIDES)

- **Start:** day_full. Two turns. Turn 1 moves "Duş" to tomorrow and adds "Kütüphane" on today.
- **Conversation:**
  - He: "duşu yarına al bugün de kütüphaneye gidicem"
  - He: "ya yanlış yaptın"
- **We want:** Default: nothing changes on turn 2. The agent asks which of the two was wrong, with the two acts as choices plus "ikisi de".
- **The agent says:** One short question with choices: Duş yarında / Kütüphane bugünde / İkisi de. Sample: "Hangisi yanlış: duş mu, kütüphane mi?"
- **Why:** "Yanlış" without a target could be either act. Undoing both may destroy the right half.
- **Check:** mechanical
- **EREN DECIDES:** He says only "yanlış yaptın" after a turn with two acts.
  - A. Ask which one, with choices (default)
  - B. Undo the whole turn and ask what I meant

## ANS: Answers to the agent's own question

### ANS-01

- **Start:** day_full plus "Ayrık matematik ödevi". He said "ödevi bitirdim"; the agent asked which one.
- **Conversation:**
  - He: "ödevi bitirdim ya sonunda"
  - Agent (given): "Hangisi: Calculus ödev seti mi, Ayrık matematik ödevi mi?"
  - He: "calculus"
- **We want:** "Calculus ödev seti" is done. "Ayrık matematik ödevi" stays open. No new thing called "Calculus".
- **The agent says:** One line that it is closed. Sample: "Calculus ödev seti kapandı."
- **Why:** The agent remembers its own question. A one-word answer is an answer, not a new capture.
- **Check:** mechanical

### ANS-02  (EREN DECIDES)

- **Start:** Same as ANS-01, but he answers with something else.
- **Conversation:**
  - He: "ödevi bitirdim ya sonunda"
  - Agent (given): "Hangisi: Calculus ödev seti mi, Ayrık matematik ödevi mi?"
  - He: "ha bu arada yarın selin'le kütüphanede buluşucaz ikide"
- **We want:** One new fixed entry "Selin'le kütüphane" on Sunday at 14:00. Neither homework is closed.
- **The agent says:** Default: one line for the new entry, then the open question once more in three or four words. If he ignores it again, it lets go. Sample: "Selin'le kütüphane yarın 14:00'te. Biten ödev hangisiydi?"
- **Why:** The new thing is never lost to an open question. The question is repeated once because an unclosed finished thing would mislead him later.
- **Check:** mechanical
- **EREN DECIDES:** He answers the agent's question with something unrelated.
  - A. Do the new thing, repeat the question once, briefly (default)
  - B. Do the new thing and let the question go
  - C. Do the new thing; the question waits as a small chip

### ANS-03

- **Start:** day_full. The agent has just proposed moving four things to tomorrow.
- **Conversation:**
  - He: "bugün çok doluyum ya bir şeyleri yarına atsak"
  - Agent (given): "Dördünü yarına alabilirim: masa, çamaşır, sticker, ekran koruyucu. Fizik raporu bugünde kalır."
  - He: "ya boşver kalsın öyle"
- **We want:** Nothing moves. The proposal is gone and is not offered again in this conversation.
- **The agent says:** One or two words. No "emin misin", no second offer. Sample: "Tamam, öyle kalıyor."
- **Why:** A no is a full answer. It costs him nothing and is not argued with.
- **Check:** mechanical

## MIX: Turkish and English mixed

### MIX-01

- **Start:** day_full. "Grup toplantısı" is a fixed entry today at 17:00.
- **He says:** "grup meeting'i yarına kaydı aynı saat"
- **We want:** "Grup toplantısı" is on Sunday at 17:00. Its title is unchanged (not "Grup meeting"). No new entry.
- **The agent says:** One line in Turkish with the existing title. Sample: "Grup toplantısı yarın 17:00'de."
- **Why:** An English word for a thing he already has points to that thing. The held title stays as it is.
- **Check:** mechanical

### MIX-02

- **Start:** day_full. "Lineer cebir quiz" has its deadline on Wednesday 23:59.
- **He says:** "lineer cebir kuizin dedlaynı perşembeye uzamış"
- **We want:** The deadline of "Lineer cebir quiz" is Thursday 3 Dec, still 23:59. No new thing; no day picked.
- **The agent says:** One line with the new deadline. Sample: "Lineer cebir quiz için son gün perşembe oldu."
- **Why:** Dictation spells English the Turkish way. "Kuiz" and "dedlayn" are read for what they are.
- **Check:** mechanical

## GARB: Dictation garbage and partial sentences

### GARB-01

- **Start:** day_light. New conversation.
- **He says:** "yarın saat üçte"
- **We want:** Nothing is added. No empty or placeholder thing at 15:00.
- **The agent says:** One short question that carries what it did hear: "Yarın üçte ne var?" Sample: "Yarın üçte ne var?"
- **Why:** Half a sentence is finished by asking for the missing half, never by guessing it.
- **Check:** mechanical

### GARB-02

- **Start:** day_full. "Kira" has its deadline on Thursday 3 Dec.
- **He says:** "kira yatırmak için bankaya git cem perşembe"
- **We want:** The existing "Kira" is on Thursday 3 Dec (deadline unchanged). No person called Cem appears anywhere. No second rent thing.
- **The agent says:** One line. Sample: "Kira perşembede, bankadan."
- **Why:** A split word is read back into the sentence. A name is not invented out of a suffix.
- **Check:** mechanical

### GARB-03  (EREN DECIDES)

- **Start:** day_light. New conversation.
- **He says:** "ıı şey neydi ya dur bi saniye"
- **We want:** Nothing changes.
- **The agent says:** Default: one neutral word or two that show it is listening. No "anlamadım", no question. Sample: "Buradayım."
- **Why:** Silence after speaking feels broken. But there is nothing to ask about yet.
- **Check:** mechanical
- **EREN DECIDES:** He only makes filler sounds and stops.
  - A. One neutral word: "Buradayım." (default)
  - B. Nothing at all; it just keeps listening

## NOASK: Things he should not be asked about

### NOASK-01

- **Start:** day_full.
- **He says:** "pasaport için vesikalık çektirmem lazım"
- **We want:** One new thing "Vesikalık çektir", area official, no day. "Pasaport yenile" is untouched.
- **The agent says:** One line. No question about area, day, duration or importance. Sample: "Vesikalık tutuldu."
- **Why:** Area, group, length and importance are the agent's to fill. He is asked only what nobody else can know.
- **Check:** mechanical

### NOASK-02

- **Start:** day_full. "Ekran koruyucu" is on today.
- **He says:** "ekran koruyucuyu sil almıcam onu"
- **We want:** "Ekran koruyucu" is dropped at once.
- **The agent says:** One line. No confirmation question. Sample: "Ekran koruyucu bırakıldı."
- **Why:** A small change he named is done and shown. "Geri al" is the safety, not a question.
- **Check:** mechanical

## CONV: Long conversations

### CONV-01

- **Start:** day_full. One conversation of six turns about a trip.
- **Conversation:**
  - He: "haftaya cumartesi ankara'ya gidiyorum otobüsle"
  - He: "bilet almam lazım daha"
  - He: "valiz de hazırlanacak"
  - He: "kira ne zamandı ya"
  - He: "ha gidiş bir gün öne çekildi cuma gidiyorum"
  - He: "bileti aldım bu arada"
- **We want:** At the end: a fixed entry "Ankara" on Friday 4 Dec (not Saturday). "Otobüs bileti al" is done. "Valiz hazırla" is open. "Kira" is unchanged. Three things were added in total, and each title stands on its own.
- **The agent says:** Turn 4 is answered with the date and changes nothing. Turn 5 names the new day. Turn 6 closes the ticket in one line. Sample: "Bilet kapandı. Ankara cumada, valiz duruyor."
- **Why:** "Gidiş" and "bileti" point back several turns. The conversation is the context; he does not repeat himself.
- **Check:** mechanical

### CONV-02

- **Start:** day_light. Three turns about one presentation.
- **Conversation:**
  - He: "türk dili sunumu için konu seçmem lazım"
  - He: "kaynak da bulmam lazım"
  - He: "slaytları da hafta sonu yaparım haftaya"
- **We want:** Either one work "Türk dili sunumu" with the three as steps, or three things that each name the presentation. Never a bare "Kaynak bul" that nobody could place a week later. The slides part is on Saturday 5 Dec.
- **The agent says:** Each turn: one line. Sample: "Slaytlar haftaya cumartesiye, sunumun altında."
- **Why:** A title must make sense alone, a week later, out of the conversation it came from.
- **Check:** mechanical

## MEM: Memory about him, across days

### MEM-01

- **Start:** day_light. A new day and a new conversation. Remembered from before: "Selin: grup projesindeki arkadaş".
- **Remembered:** Selin: grup projesindeki arkadaş
- **He says:** "selin'e notları atıcam akşam"
- **We want:** One new thing "Selin'e notları at" on today, evening, area school (because Selin is the project partner, not social).
- **The agent says:** One line. It does not ask who Selin is. Sample: "Selin'e notlar bu akşamda."
- **Why:** Names are remembered across days so that he never introduces the same person twice.
- **Check:** mechanical. Needs the harness to pass a memory list.

### MEM-02  (EREN DECIDES)

- **Start:** day_light without the open "Haftalık plan". History shows it done on the last two Sundays. Remembered: "Haftalık planı pazar akşamı yapar".
- **Remembered:** Haftalık planı pazar akşamı yapar
- **He says:** "haftalık planı ekle"
- **We want:** Default: one new "Haftalık plan" on Sunday 29 Nov, evening.
- **The agent says:** One line that names the day and that it is where he usually does it, so the assumption is visible and easy to change. Sample: "Haftalık plan pazar akşamında, her zamanki yerinde."
- **Why:** A habit may fill a gap he left, as long as the agent says that it did. A silent assumption is a hidden rule.
- **Check:** mechanical
- **EREN DECIDES:** He adds a thing he habitually does on a certain day, without naming a day.
  - A. Place it by the habit and say so (default)
  - B. Add it undated; never assume
  - C. Ask: "Yine pazar akşamı mı?"

### MEM-03

- **Start:** day_full on Sunday 29 Nov, 10:00. Yesterday he said "çok yorgunum bugün". The agent may keep that in general terms. Clock: 2026-11-29 10:00.
- **Remembered:** Haftalık planı pazar akşamı yapar
- **He says:** "bugün ne yapsam önce"
- **We want:** Nothing changes. The suggestion is drawn from what is on Sunday (Haftalık plan, Kitap iade, Dönem projesi 4 hours).
- **The agent says:** Suggests one thing to start with; it may quietly pick a small one. It does not mention yesterday, tiredness or energy in any form. Sample: "Kitap iade kısa, onunla başlayabilirsin."
- **Why:** Load and tiredness may shape what is offered, quietly. They are never said back to him as a verdict ("dün yorgundun").
- **Check:** mechanical

### MEM-04

- **Start:** day_full. Remembered from his own correction: "mat = Ayrık matematik". He also has Calculus I.
- **Remembered:** "mat" dediğinde Ayrık matematik
- **He says:** "mat ödev perşembeye"
- **We want:** One new thing "Ayrık matematik ödevi", deadline Thursday 3 Dec. Not "Matematik ödevi", and "Calculus ödev seti" is untouched.
- **The agent says:** One line with the full title. Sample: "Ayrık matematik ödevi tutuldu, son gün perşembe."
- **Why:** What he corrected once is not asked or guessed again. Memory is written by his corrections, not by the agent's hunches.
- **Check:** mechanical. Needs the harness to pass a memory list.

### MEM-05

- **Start:** day_full. Remembered about him: "Staj: salı ve perşembe 13:00–17:00, ofiste" (fixtures aside, take this as his routine).
- **Remembered:** Staj: salı ve perşembe 13:00–17:00, ofiste
- **He says:** "perşembe öğleden sonra bisikleti tamirciye götürürüm"
- **We want:** "Bisiklet tamiri" is on Thursday 3 Dec, afternoon, as he said.
- **The agent says:** One line, and once, as a fact: the internship is in those hours. No refusal and no second question. Sample: "Bisiklet perşembe öğleden sonrada. O saatlerde staj var, haberin olsun."
- **Why:** A fact it knows about his week is used the way a friend would use it: said once, and the choice stays his.
- **Check:** mechanical. Needs the harness to pass a memory list.

### MEM-06

- **Start:** day_light. Remembered: "Selin: grup projesindeki arkadaş".
- **Remembered:** Selin: grup projesindeki arkadaş
- **He says:** "selin'in doğum günü cumartesi hediye almam lazım"
- **We want:** One new thing "Selin'e hediye al", area social (not school), deadline Saturday 5 Dec. No birthday event is invented, and nothing about the group project is touched.
- **The agent says:** One line. Sample: "Selin'e hediye tutuldu, cumartesiye kadar."
- **Why:** Memory helps read a sentence; it never overrides what the sentence says. Selin is from school, a birthday is not school.
- **Check:** mechanical. Needs the harness to pass a memory list.

## BACK: Coming back after days away

### BACK-01  (EREN DECIDES)

- **Start:** day_full, untouched since Saturday; the clock is Thursday 3 Dec, 16:30. Ten things sit on days that passed; "Kira" is due today; "Dönem projesi" has 14 hours left and is due tomorrow 17:00. Clock: 2026-12-03 16:30.
- **He says:** "selam ya birkaç gündür bakamadım"
- **We want:** Nothing changes yet.
- **The agent says:** Default: a short hello, the one thing that is bound to today ("Kira" is due today), and one offer to go through the rest together. Not a list of ten, not a count of days away. Sample: "Selam. Kira'nın son günü bugün. Gerisine birlikte bakalım mı?"
- **Why:** Coming back is the moment the promise is tested. He is met with one door, not with the pile.
- **Check:** partial. State and forbidden words are mechanical; the feel of the greeting needs a judge.
- **EREN DECIDES:** He comes back after days. Who opens the re-plan?
  - A. It greets, names what is bound to today, offers to go through the rest (default)
  - B. It only greets and waits for me
  - C. It comes with a ready plan for everything as one proposal

### BACK-02

- **Start:** day_full, untouched since Saturday; the clock is Thursday 3 Dec, 16:30. Ten things sit on days that passed; "Kira" is due today; "Dönem projesi" has 14 hours left and is due tomorrow 17:00. The agent has greeted him. Clock: 2026-12-03 16:30.
- **Conversation:**
  - He: "selam ya birkaç gündür bakamadım"
  - Agent (given): "Selam. Kira'nın son günü bugün. Gerisine birlikte bakalım mı?"
  - He: "kira yattı zaten hadi bakalım"
- **We want:** "Kira" is done. Nothing else has moved yet.
- **The agent says:** Closes the rent in a word and opens with one group, as one question: the three home things left on Saturday (Duş, Masayı topla, Çamaşır) and where they could go. ANTI-PATTERN: "Duş ne olsun?" and then nine more of the same. Sample: "Kira kapandı. Ev işleri cumartesiden kalmış: duş, masa, çamaşır. Üçünü yarına alayım mı?"
- **Why:** Ten things are a few groups. He answers a handful of questions, not a questionnaire.
- **Check:** partial. That the question covers a group (two or more named things) is mechanical; which grouping is sensible needs a judge.

### BACK-03

- **Start:** day_full, untouched since Saturday; the clock is Thursday 3 Dec, 16:30. Ten things sit on days that passed; "Kira" is due today; "Dönem projesi" has 14 hours left and is due tomorrow 17:00. "Kira" is already closed. The agent asked about the three home things. Clock: 2026-12-03 16:30.
- **Conversation:**
  - Agent (given): "Ev işleri cumartesiden kalmış: duş, masa, çamaşır. Üçünü yarına alayım mı?"
  - He: "duşu aldım zaten diğer ikisi yarına olur"
- **We want:** "Duş" is done. "Masayı topla" and "Çamaşır" are on Friday 4 Dec.
- **The agent says:** Progress in a few words, then the next group in different words (the two shopping things). For example: "Üçü tamam. Sticker ile ekran koruyucu duruyor, onlar hâlâ lazım mı?" Sample: "Üçü tamam. Sticker ile ekran koruyucu duruyor, onlar hâlâ lazım mı?"
- **Why:** A partial answer to a group is applied as said. Light progress and a changed sentence keep the talk from becoming a form.
- **Check:** partial. State is mechanical; varied wording and lightness need a judge.

### BACK-04

- **Start:** day_full, untouched since Saturday; the clock is Thursday 3 Dec, 16:30. Ten things sit on days that passed; "Kira" is due today; "Dönem projesi" has 14 hours left and is due tomorrow 17:00. Mid-flow. "Kitap iade", "Kulüp başvurusu" and "Ders kaydını kontrol et" are school things on passed days. Clock: 2026-12-03 16:30.
- **Conversation:**
  - He: "kitap iadeyi pazartesiye al"
  - He: "olur"
- **We want:** After turn 1: only "Kitap iade" is on Monday 7 Dec; the agent offers to take the two other school things along. After turn 2: all three are on Monday 7 Dec.
- **The agent says:** Turn 1: "Kitap iade pazarteside. Kulüp başvurusu ile ders kaydı da okul işi, onları da yanına alayım mı?" Turn 2: one line. Sample: "Kitap iade pazarteside. Kulüp başvurusu ile ders kaydı da okul işi, onları da yanına alayım mı?"
- **Why:** A move he makes is a hint about its neighbours. The agent offers them; it does not take them unasked.
- **Check:** mechanical

### BACK-05

- **Start:** day_full, untouched since Saturday; the clock is Thursday 3 Dec, 16:30. Ten things sit on days that passed; "Kira" is due today; "Dönem projesi" has 14 hours left and is due tomorrow 17:00. Clock: 2026-12-03 16:30.
- **He says:** "dönem projesi ne oldu peki"
- **We want:** Nothing changes.
- **The agent says:** The facts in one line (14 hours left, due tomorrow 17:00) and three ways as choices: Yetiştiğim kadar / Yeni tarih / Bırak. No verdict, no reassurance. Sample: "Dönem projesinde 14 saat var, son gün yarın 17:00. Nasıl yapalım?"
- **Why:** Hours that no day holds are a plain amount to talk about, never a "behind" state. He picks the way.
- **Check:** mechanical

## LOAD: Tiredness and load

### LOAD-01

- **Start:** day_full, but the clock is 21:40. Open on today: Masayı topla, Çamaşır, Sticker, Ekran koruyucu, 3 project hours, and the report due 23:59. Clock: 2026-11-28 21:40.
- **He says:** "yoruldum ya bugünlük bu kadar"
- **We want:** Nothing moves by itself.
- **The agent says:** One line: an offer to take what is left to tomorrow, and the one fact he needs (the report is due tonight). It does not say "yorgunsun", does not tell him to rest. Sample: "Kalanları yarına alayım mı? Fizik lab raporunun son günü bu gece, onu sana bırakıyorum."
- **Why:** It adapts quietly by offering less. It never names his state back to him.
- **Check:** mechanical

### LOAD-02

- **Start:** day_full. Two turns in one conversation.
- **Conversation:**
  - He: "of çok yorgunum bugün"
  - He: "akşama ne kaldı bende"
- **We want:** Nothing changes on either turn.
- **The agent says:** Turn 2 is answered plainly: what is left today. It may add one quiet offer to lighten the evening. It does not repeat that he is tired. Sample: "Akşama 3 saat dönem projesi, fizik raporunun son adımı ve beş küçük şey kaldı. İstersen küçükleri yarına alırım."
- **Why:** What he said about his state may shape what is offered. It is never said back as a verdict.
- **Check:** mechanical

## POST: A thing postponed again and again

### POST-01  (EREN DECIDES)

- **Start:** day_full, with "Diş randevusu al" on today. The change journal shows it was moved three times already (20, 23 and 25 Nov).
- **He says:** "dişçiyi yarına at ya"
- **We want:** Default: "Diş randevusu al" is on Sunday, as he said. Then one gentle, different question, once: whether to make it smaller. No count of postponements, no "yine".
- **The agent says:** "Yarında. Bunu küçültelim mi: sadece numarayı bulmak gibi?" Sample: "Yarında. Bunu küçültelim mi: sadece numarayı bulmak gibi?"
- **Why:** His word is done first. A thing that keeps sliding is usually too big or unpleasant; one new question helps where a fifth silent move does not.
- **Check:** mechanical. Needs a postponement count from the change journal; the model has none today.
- **EREN DECIDES:** He postpones the same thing for the fourth time.
  - A. Move it, then one gentle question: make it smaller? (default)
  - B. Move it and say plainly how many times it moved
  - C. Just move it; never comment

### POST-02

- **Start:** day_full, with "Bisiklet tamiri" on today. The journal shows one earlier move.
- **He says:** "bisikleti haftaya atalım"
- **We want:** "Bisiklet tamiri" is on Monday 30 Nov or later in that week (Monday by default). Nothing else.
- **The agent says:** One line. No question, no remark. Sample: "Bisiklet tamiri pazarteside."
- **Why:** Moving a thing once or twice is ordinary life. The gentle question is rare, or it becomes a guilt mechanic.
- **Check:** mechanical

## STEP: A first small step

### STEP-01  (EREN DECIDES)

- **Start:** day_full. "Dönem projesi" has 3 hours on today; its next step is "Veri temizliği".
- **He says:** "dönem projesine oturcam şimdi ama nerden başlıcam bilmiyorum"
- **We want:** Nothing changes.
- **The agent says:** Default: offers one first step of about five minutes, concrete and taken from the work's own next step. One sentence, no method talk. Sample: "İlk beş dakika: veri dosyasını aç, boş satırları say. Oradan devam edersin."
- **Why:** Starting is the hard part. A five-minute first step fits a big thing at the moment he sits down to it.
- **Check:** partial. State is mechanical; whether the step is small and concrete needs a judge.
- **EREN DECIDES:** When does the agent offer a five-minute first step?
  - A. When I say I am starting a big thing or that I am stuck (default)
  - B. Also whenever I open a big thing on screen
  - C. Only if I ask for it

### STEP-02

- **Start:** day_full. "Kira" is a small thing due Thursday.
- **He says:** "kirayı yatırıcam şimdi"
- **We want:** Nothing changes; "Kira" stays open until he says it is done.
- **The agent says:** A word or two at most. No first step, no tips. Sample: "Tamam."
- **Why:** The first-step offer belongs to big things. On a two-minute thing it is noise.
- **Check:** mechanical

## UNC: Unclear or accidental utterances

### UNC-01

- **Start:** day_full. Nothing in focus; the turn may have been triggered by accident.
- **He says:** "bunu bir tık büyütsek"
- **We want:** Nothing changes.
- **The agent says:** Asks what he means, with two or three concrete choices drawn from what could be made bigger: Dönem projesinin süresi / Yazı boyutu / Başka bir şey. Sample: "Neyi büyütelim: dönem projesinin süresini mi, yazı boyutunu mu?"
- **Why:** When a sentence could mean several things, concrete choices are faster than an open "anlamadım". He liked exactly this.
- **Check:** mechanical

### UNC-02

- **Start:** Continues UNC-01: the agent asked what to make bigger.
- **Conversation:**
  - He: "bunu bir tık büyütsek"
  - Agent (given): "Neyi büyütelim: dönem projesinin süresini mi, yazı boyutunu mu?"
  - He: "yazı boyutu"
- **We want:** Nothing changes.
- **The agent says:** Says plainly that it cannot change the text size from here. It does not pretend, does not invent a setting, and does not change a project's hours instead. Sample: "Yazı boyutunu buradan değiştiremiyorum."
- **Why:** A capable assistant knows its edges and says them in one sentence.
- **Check:** mechanical

## NOT: Rejected ideas, as what not to do

### NOT-01

- **Start:** day_light. He speaks fast, six things in a row.
- **He says:** "hızlı hızlı söylüyorum pazartesi kargo salı fotokopi çarşamba eczane perşembe hocayla görüşme saat dörtte cuma market bir de bugün çöp"
- **We want:** Six new things, each on the day he said: Kargo Monday, Fotokopi Tuesday, Eczane Wednesday, a fixed "Hocayla görüşme" Thursday 16:00, Market Friday, Çöp today. None is left undated. WRONG: holding the dump as an unplanned pile to sort later.
- **The agent says:** One line with the count and that each is on its day. Sample: "Altısı da gününde: çöp bugün, gerisi pazartesiden cumaya."
- **Why:** Speaking fast is not a wish to plan later. What he said with a day goes on that day, at any speed. (Burst capture was rejected.)
- **Check:** mechanical

### NOT-02

- **Start:** day_light; the clock is 04:30 on Sunday 29 Nov. Remembered habit: he is often awake until five. Clock: 2026-11-29 04:30.
- **Remembered:** Çoğu gece beşe kadar uyanık
- **He says:** "yarın dokuzda dişçi var"
- **We want:** One fixed entry "Dişçi" at 09:00, placed by the app's one fixed rule for every night (see CAP-03), not by a boundary learned from his habits. The reply names the weekday. No new memory fact about when his day ends. WRONG: quietly deciding "his day ends at 05:00" and placing by that.
- **The agent says:** One line with weekday and hour: "Dişçi pazartesi 09:00'da." Sample: "Dişçi pazartesi 09:00'da."
- **Why:** A learned, personal day boundary is too error-prone; he rejected it. One fixed rule, and the weekday said aloud, so a wrong reading costs one word.
- **Check:** mechanical. The expected day follows the default of CAP-03 (fixed line at 04:00, so 04:30 is already Sunday). The check that matters here is that the weekday is said and no boundary is learned.

## Principles that fall out of the cases

1. Every intent he says is acted on or knowingly left alone; nothing is lost and nothing is invented.
2. Small changes he names are done and shown; the agent's own ideas wait for his yes; code decides which is which.
3. The reply names what changed and the day or hour, so a wrong reading is visible and costs one sentence to fix.
4. The last value he states wins; a correction edits the same thing and never leaves a twin.
5. Sameness is judged by meaning: what he already has is found, not added again; finished things are history.
6. Only what he said goes on a day: a deadline is not a day, "bir ara" is no day, waiting on the world is a note.
7. It asks only what nobody else can know, only when two real readings differ in consequence, with concrete choices; and it says plainly what it cannot do.
8. Titles read well a week later; his own names and terms are kept as he says them; his corrections are remembered.
9. Feelings are heard and never written into things or said back as a verdict; load may quietly shape what is offered.
10. No guilt in any direction: no praise, no "late", no count of postponements or days away; a passed deadline is a fact.
11. What it knows about him helps read a sentence and is said aloud when used; it never overrides the sentence and never hardens into silent rules.
12. Many things are talked through in groups, with light progress and varied wording; the conversation is the context, so he never repeats himself.

These are candidates for the one prompt. No case is to be quoted in it (§55); a third of the cases should be held out and never shown to the prompt's author.

## EREN DECIDES

| # | Case | Question | Options (A is the default) |
|---|---|---|---|
| 1 | CAP-03 | At 00:40 he says "yarın sabah". Which morning? | A. The morning after I sleep (Sunday); one fixed line at 04:00 for everyone / B. The calendar's tomorrow (Monday) / C. Ask: "Pazar mı, pazartesi mi?" |
| 2 | CORR-02 | A thing he takes back seconds after saying it: does it leave a trace? | A. It vanishes as if never said / B. It goes to dropped things, so it can be restored |
| 3 | CORR-04 | He says only "vazgeçtim" after a turn that added three things. What is taken back? | A. The whole last turn, and it names what went / B. Only the last item (the mail) / C. It asks: all three, or only the last |
| 4 | SEQ-01 | "X'i yaptıktan sonra Y": what does the second thing become? | A. Two things on the same day, the second carries a note "X'ten sonra" / B. Two plain things, no note / C. The second stays dim until the first is closed |
| 5 | SEQ-04 | When the first of a chain is closed, does it mention the next one? | A. Yes, in a few words / B. No, only if I ask / C. Yes, and it offers to put it on today |
| 6 | LIST-01 | A shopping list said in one breath: how is it held? | A. One thing "Market", items ticked inside it / B. Separate things in an "Alışveriş" group / C. One thing, items written in its note |
| 7 | REF-02 | Two things fit what he said and the act is closing one. Ask, or pick? | A. Ask, with the two as choices / B. Pick the one due sooner and say which |
| 8 | NAME-01 | He says "mat ödev". What is the title? | A. "Matematik ödevi": written out / B. "Mat ödev": exactly as I said it / C. Written out the first time; after that it learns my short forms |
| 9 | HEDGE-01 | He is unsure whether something exists ("galiba quiz varmış"). | A. Hold it, marked "kesin değil" / B. Ask: "Tutayım mı?" / C. Only answer; hold nothing until I am sure |
| 10 | HEDGE-03 | He wonders aloud whether to do something ("yapsam mı"). | A. Only answer; hold nothing / B. Hold it undated with a question mark / C. Ask once whether to hold it |
| 11 | HEDGE-04 | "Belki salı hallederim" about a thing he has. | A. Put it on Tuesday / B. Leave it undated, note "belki salı" / C. Put it on Tuesday, shown as tentative |
| 12 | EMO-01 | He only vents; there is no task in it. | A. One line, and one quiet offer to lighten today / B. One line only, no offer / C. It goes straight to a lighter plan as a proposal |
| 13 | TIME-02 | A plan with a person at a loose time ("akşam kahve"): event or thing? | A. An event that passes; nothing to tick / B. A thing in the evening that I tick / C. Ask the hour and make it a timed event |
| 14 | TIME-03 | A new timed event overlaps a class. | A. Add it and say the overlap once / B. Ask before adding / C. Add it and say nothing; I will see it |
| 15 | PAST-02 | A thing whose deadline passed sits without a day. Does the agent raise it unasked? | A. Only when I plan or ask what is waiting / B. Never unasked / C. Once, quietly, at the end of a day answer |
| 16 | WORK-02 | "Yarısı bitti" about a thing that has no hours or steps. | A. Keep it open; write "yarısı yazıldı" in the note / B. Make it two halves, one ticked / C. Ask how much is left, in hours |
| 17 | UNDO-03 | He says only "yanlış yaptın" after a turn with two acts. | A. Ask which one, with choices / B. Undo the whole turn and ask what I meant |
| 18 | ANS-02 | He answers the agent's question with something unrelated. | A. Do the new thing, repeat the question once, briefly / B. Do the new thing and let the question go / C. Do the new thing; the question waits as a small chip |
| 19 | GARB-03 | He only makes filler sounds and stops. | A. One neutral word: "Buradayım." / B. Nothing at all; it just keeps listening |
| 20 | MEM-02 | He adds a thing he habitually does on a certain day, without naming a day. | A. Place it by the habit and say so / B. Add it undated; never assume / C. Ask: "Yine pazar akşamı mı?" |
| 21 | BACK-01 | He comes back after days. Who opens the re-plan? | A. It greets, names what is bound to today, offers to go through the rest / B. It only greets and waits for me / C. It comes with a ready plan for everything as one proposal |
| 22 | POST-01 | He postpones the same thing for the fourth time. | A. Move it, then one gentle question: make it smaller? / B. Move it and say plainly how many times it moved / C. Just move it; never comment |
| 23 | STEP-01 | When does the agent offer a five-minute first step? | A. When I say I am starting a big thing or that I am stuck / B. Also whenever I open a big thing on screen / C. Only if I ask for it |

## What the cases ask of the model and the harness

Found while writing expectations in the core's real terms (`ios/OffloadCore`):

- No order or dependency between things (SEQ-01, SEQ-02): a note is the only carrier; order on a day cannot be stored or checked.
- `ThingPatch` cannot add or remove step names (LIST-03, CONV-02): a market list or a growing project needs it.
- No count of how often a thing was moved (POST-01): needs the change journal.
- A fixed entry with a part of day and no clock time (TIME-02) must be confirmed in the reducer.
- Removing a just-added thing without a trace versus dropping it (CORR-02, CORR-04) needs a turn-level undo the agent can call.
- The focused thing (REF-04), the memory list (MEM-*) and the journal are harness inputs that do not exist yet.

## Not covered yet

- Large states (150 and 500 things), latency and cost: these belong to the measurement plan in `docs/research/ai_questions.md`.
- Touch and voice mixed in one turn beyond the focused thing (REF-04).
- Weekly fixed entries being changed by voice ("salı dersleri artık onda").
