# Pop sentences, 2026-12-09 (ROUTE A7, open item H4)

Every sentence shown inside a thing's opened pop, where it comes from, when it shows, and one copy pass
so the pop reads as one voice with the home's header sentence (`docs/research/header_voice.md`) and the
bot's lines (`agent_system.txt`, VOICE). A work order for the app session; this file wins over the
strings audit where they overlap.

## How the pop is built (from the code)

`ios/Offload/Offload/Pop/HomeWithPop.swift:7-24` builds the pop from three kit calls:

1. The head: the thing's own row (`HomeData.row`), with its area word, its facts (a passed time such as
   "dün 15:00"), its hour cell and its leaf. For today's share of a work, also the band
   (`PopHost.swift:425-441`).
2. The sentence: `Home.sentence` (`ios/OffloadKit/Sources/OffloadKit/Home.swift:391-421`) returns facts
   (dim, joined with a space) and one request (strong, on its own line), rendered by `Words.say`
   (`ios/Offload/Offload/Words.swift:233-257`).
3. The menu: `Home.choices` (`Home.swift:253-295`), rendered by `Words.choice` (`Words.swift:208-230`),
   then "ya da söyle" under it (`PopHost.swift:329`).

Fixed entries (`kind == .fixed`) get no sentence and no menu (`Home.swift:392`, `:254`). Day-line
entries do not open a pop today (open item H18).

## Every sentence, by when it shows

Columns: key, when it shows, current Turkish, current English.

### Head and band

| Key | When | Turkish | English |
|---|---|---|---|
| `row.note.done` | head of a closed thing | bitti | done |
| `row.note.dropped` | head of a dropped thing | bıraktın | let go |
| `due.passed` | hour cell, deadline passed | geçti | passed |
| `due.days %lld` | hour cell, deadline 2 or more days ahead | %lld gün | %lld day / %lld days |
| `day.today` | hour cell, due today with no time | Bugün | Today |
| (built) `Words.passed` | head facts, a time or part of day on an earlier day (§69) | dün 15:00, dün akşam, cumartesi 15:00, 26 Kasım 15:00 | yesterday 3:00 PM and so on |
| `band.done %@` | band, today's share of a work | %@ saati bitti | %@ hours done |
| `band.today` | band, middle | bugün | today |
| `band.due %@ %@` | band, right, the work's deadline | %1$@ %2$@ teslim | due %1$@ %2$@ |

### Facts (dim)

| Key | When | Turkish | English |
|---|---|---|---|
| (his note, verbatim) | any open thing with a note | | |
| `say.closed` | a closed thing | Bitti. | Done. |
| `say.dropped` | a dropped thing | Bıraktın. | You let it go. |
| `say.noShareToday` | a work with no share today, or today's share skipped | Bugün için payı yok. | No time set for it today. |
| `say.nextShare %@ %@` | after the above, when a later share exists | Sıradaki pay %1$@, %2$@. | Next share %1$@, %2$@. |
| `say.shareClosed` | today's share closed | Bugünkü kısım kapandı. | Today’s part is closed. |
| `say.freeUntil %@` | today's share open, hours, nothing on now, a fixed entry later today | Şimdi ile %@ arası boş. | You are free until %@. |
| `say.deadlinePassed` | a small thing with no day whose deadline passed | Teslim tarihi geçti. | The due date has passed. |
| (built) `say.passed` | on today because its time or part of day passed on an earlier day | Dün 15:00. / Dün akşam. / Cumartesi 15:00. | Yesterday 3:00 PM. |
| `say.holding %@` | planned for a later day | %@ için tutuyorum. | Holding it for %@. |
| `say.lastHour %@` | a deadline ahead with a time, no day of its own | Son saat %@. | Last hour %@. |
| `say.undated` | no day, no deadline | Tarihi yok, ben tutuyorum. | No date; I am holding it. |

### Requests (strong, one per pop)

| Key | When | Turkish | English |
|---|---|---|---|
| `say.reopen` | closed, dropped, or a skipped share | İstersen geri açayım. | I can reopen it. |
| `say.shareToday` | a work with no share today | İstersen bugüne pay koyayım. | I can give it time today. |
| `say.allDone` | today's share closed | Hepsi bittiyse kapatayım. | If it is all done, I’ll close it. |
| `say.closeWhenDone` | today's share open | Bitince kapatayım. | I’ll close it when it’s done. |
| `say.newDate` | deadline passed, no day | Yeni bir tarih koyalım mı? | Shall we set a new date? |
| `say.closeIfDone` | on today (its day, its time, a pick, or its deadline is today) | Yaptıysan kapatayım. | If you did it, I’ll close it. |
| `say.bringToday` | a later day, a deadline ahead, or undated on a fuller day | İstersen bugüne alayım. | I can move it to today. |
| `say.bringForward` | undated, and today weighs light or open | İstersen öne alayım. | I can bring it forward. |

### Menu

| Key | When | Turkish | English |
|---|---|---|---|
| `choice.done` | most open things; a share | Bitti | Done |
| `choice.notToday` | on today by its day or time; a share | Bugün değil | Not today |
| `choice.tomorrow` | under "Bugün değil" | Yarına | To tomorrow |
| `choice.pickDay` | under "Bugün değil", then the four days after tomorrow (weekday names) | Bir gün seç | Pick a day |
| `choice.later` | under "Bugün değil", only without a deadline | Sonra | Later |
| `choice.toToday` | not on today | Bugüne al | Move to today |
| `choice.drop` | open things; under "Bütün iş…" | Bırak | Let go |
| `choice.newDate` | deadline passed; then Yarın, Pazartesi, Cuma | Yeni tarih | New date |
| `choice.undated` | deadline passed | Tarihsiz kalsın | Keep it undated |
| `choice.less` | today's share open, then amounts | Daha az yaptım… | I did less… |
| `choice.more` | today's share closed, then amounts | Biraz daha yaptım… | I did a bit more… |
| `choice.halfHour` | an amount | Yarım saat | Half an hour |
| `choice.hours %@` | an amount | %@ saat | %@ hours |
| `choice.steps %@` | an amount | %@ adım | %@ steps |
| `choice.whole` | a work | Bütün iş… | The whole work… |
| `choice.allDone` | under "Bütün iş…"; today's share closed | Hepsi bitti | All done |
| `choice.restore` | closed, dropped, skipped | Geri aç | Reopen |
| `choice.shareToday` | a work with no share today | Bugüne pay koy | Give it time today |
| `day.tomorrow` | a day in a day list | Yarın | Tomorrow |
| `pop.orSay` | under every menu | ya da söyle | or say it |

## The copy pass

The voice to match: the header says how a day feels in a few plain words ("Bugün hafif.", "Hepsi bugüne
sığıyor."); the bot says what it did or offers one thing in the first person ("Bugünlük kaldırdım.",
"Provayı yarına alayım mı?"). The pop already mostly speaks that way: a fact, then "-ayım". The changes
below fix the few lines that use a second word for the same thing, a "we", a countdown, a fact said
twice, or English that is not English.

### Final strings

| Key | Turkish | English | Change and reason |
|---|---|---|---|
| `say.closeIfDone` | Yaptıysan kapatayım. | If you did it, I’ll close it. | Unchanged: already right. |
| `say.passed` (built) | Dün 15:00. | Yesterday 3:00 PM. | Unchanged: the passed time as a plain fact, said once in the bot's line (§69). |
| `say.closeWhenDone` | Bitince kapatayım. | I’ll close it when it’s done. | Unchanged. |
| `say.bringToday` | İstersen bugüne alayım. | I can move it to today. | Unchanged. |
| `say.reopen` | İstersen geri açayım. | I can reopen it. | Unchanged. |
| `say.shareToday` | İstersen bugüne pay koyayım. | I can give it time today. | Unchanged. |
| `say.undated` | Tarihi yok, ben tutuyorum. | No date; I’m holding it. | English only: the contraction every other bot line uses; the promise verb is literally true here. |
| `say.holding %@` | %@ için tutuyorum. | I’m holding it for %@. | English only: the bot speaks in the first person, as in Turkish. Code: a lower-case day word in English ("tomorrow", not "Tomorrow"). |
| `say.freeUntil %@` | Şimdi ile %@ arası boş. | You are free until %@. | Unchanged. |
| `say.noShareToday` | Bugün için payı yok. | No time set for it today. | Unchanged. |
| `say.nextShare %@ %@` | Sıradaki pay %1$@, %2$@. | Next part %1$@, %2$@. | English "part", the one English word for a share. Code: pass a lower-case day ("yarın", "tomorrow"); today it reads "Sıradaki pay Yarın". |
| `say.shareClosed` | Bugünkü pay bitti. | Today’s part is done. | One word for a share ("pay", as on the choices and in `detail.shareDone`), and "bitti", the word the menu used to close it. |
| `say.deadlinePassed` | Teslim günü geçti. | The due date has passed. | "teslim günü", as `deadline.passed` says it; one term for one thing. Said once, a plain fact. |
| `say.lastHour %@` | Teslim saati %@. | Due at %@. | "Son saat" reads as a countdown; "Last hour" is not English. The time is the fact; nothing else. |
| `say.newDate` | Yeni bir tarih vereyim mi? | Shall I give it a new date? | First person like every other request ("-ayım"), not "koyalım"; the menu under it still says "Yeni tarih". |
| `say.bringForward` | Bugün hafif; istersen bugüne alayım. | Today is light; I can move it to today. | "Öne" means nothing for a thing with no date. The reason is the header's own words, so the pop and the header say the same about today. |
| `say.allDone` | Hepsi bittiyse kapatayım. | If it’s all done, I’ll close it. | English contraction only. |
| `say.closed` | Bitti. | Done. | Words unchanged. Code: do not show it; the head row already says "bitti" (`row.note.done`), so the pop says the request alone: `case .done: return say([], .reopen)` in `Home.swift:398`. |
| `say.dropped` | Bıraktın. | You let it go. | As `say.closed`: the head already says "bıraktın"; show the request alone (`Home.swift:399`). |
| `band.done %@` | %@ bitti | %@ done | The argument becomes the amount with its unit (`Words.amount`): "4 saat bitti", "3 adım bitti", "1 hour done". Today it says "saati" for steps too, and "1 hours". |
| `band.today` | bugün | today | Unchanged. |
| `band.due.day %@` (new, replaces `band.due %@ %@` with no time) | %@ teslim | due %@ | No double space when the deadline has no time. |
| `band.due.time %@ %@` (new, replaces `band.due %@ %@` with a time) | %1$@ %2$@ teslim | due %1$@ %2$@ | Same words as now. |
| `choice.tomorrow` | Yarına | Tomorrow | English only. |
| `choice.whole` | Bütün iş… | The whole thing… | English only. |
| `choice.hours %@` | %@ saat | one: %@ hour; other: %@ hours | English plural (the rungs are ½, 1, 2). |
| `choice.steps %@` | %@ adım | one: %@ step; other: %@ steps | English plural (the rungs are 1, 2, 4). |
| `choice.done`, `choice.notToday`, `choice.pickDay`, `choice.later`, `choice.toToday`, `choice.drop`, `choice.newDate`, `choice.undated`, `choice.less`, `choice.more`, `choice.halfHour`, `choice.allDone`, `choice.restore`, `choice.shareToday`, `pop.orSay` | as now | as now | Unchanged: short, his own words, one verb each. "Bırak" stays (H15). |
| `row.note.done`, `row.note.dropped`, `due.passed`, `due.days %lld` | as now | as now | Unchanged: plain facts, no red, no "overdue". |

### What the pop now says, case by case (Turkish)

| Case | Fact line | Request | Menu |
|---|---|---|---|
| On today | (note, if any) | Yaptıysan kapatayım. | Bitti · Bugün değil… · Bırak |
| Its time passed yesterday | Dün 15:00. | Yaptıysan kapatayım. | Bitti · Bugün değil… · Bırak |
| Due today, no day of its own | (note) | Yaptıysan kapatayım. | Bitti · Bırak |
| Deadline passed, no day | Teslim günü geçti. | Yeni bir tarih vereyim mi? | Bitti · Yeni tarih… · Tarihsiz kalsın · Bırak |
| A later day | Yarın için tutuyorum. | İstersen bugüne alayım. | Bitti · Bugüne al · Bırak |
| Deadline ahead with a time | Teslim saati 23:59. | İstersen bugüne alayım. | Bitti · Bugüne al · Bırak |
| Undated, today light | Tarihi yok, ben tutuyorum. | Bugün hafif; istersen bugüne alayım. | Bitti · Bugüne al · Bırak |
| Undated, today full | Tarihi yok, ben tutuyorum. | İstersen bugüne alayım. | Bitti · Bugüne al · Bırak |
| Today's share open | Şimdi ile 17:00 arası boş. | Bitince kapatayım. | Bitti · Daha az yaptım… · Bugün değil · Bütün iş… |
| Today's share closed | Bugünkü pay bitti. | Hepsi bittiyse kapatayım. | Hepsi bitti · Biraz daha yaptım… · Geri aç |
| Work, no share today | Bugün için payı yok. Sıradaki pay yarın, 2 saat. | İstersen bugüne pay koyayım. | Bugüne pay koy · Bütün iş… |
| Closed | (none) | İstersen geri açayım. | Geri aç |
| Dropped | (none) | İstersen geri açayım. | Geri aç |

Not changed and why: the request line keeps "istersen" on offers and none on "Yaptıysan kapatayım"
(closing is the expected act; an offer to move is optional). No line names a count, a history or his
name; none uses "görev" or an exclamation mark. A fixed entry keeps no sentence and no menu (it passes by
itself); if H18 makes entries open a pop, it says only its note.

Dead keys left from the old pop (`pop.at`, `pop.on`, `pop.onPart`, `pop.undated`, `pop.weekly`,
`pop.work`) are deleted with `Words.facts` (strings audit, section e).
