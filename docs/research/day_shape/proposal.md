# The shape of the day — proposal

Feeling served: knowing in two seconds what today asks of you and when you
are free, without opening a calendar.

Trace: five answers (A line opening into a rail; B inside the overview
sentence; C markers in the flow; D shown only when planning or clashing;
E as background light), questioned from three seats, then merged.

## The answer

**One shape line, inside the overview, in words.** The overview becomes:
date · sentence · sub line · shape line. It belongs to the header, not the
tasks; the overview's own space separates it from the flow. Fixed entries
never appear in the flow and are never things.

- **The line reads from now on.** It leads with what is now or next, then
  the next free stretch: "Şimdi Fizik · 13:00'ten sonra boşsun". Passed
  entries leave the line. Consecutive entries gather like a stack:
  "Okul 08:30–15:20 · 6 ders".
- **Empty day:** no line. With a weekly schedule, the sub line says
  "Bugün saatli bir şey yok."
- **Normal day:** "Fizik 10–12 · 15:30 Diş hekimi" (routines faint,
  appointments bright; see `timed_things.md`).
- **Packed day:** "Şimdi Calculus · sonra 4 ders, 16:20'ye kadar · akşam boş".
- **At 23:00 "now" means next:** "Yarın 09:00 Calculus". The overview
  sentence turns to tomorrow too.
- **Tap the line:** the day's rail pops open from it (blur behind, bot
  beside it): entries in clock order, passed ones dim, a now mark, free
  stretches named in words ("14:00–17:00 boş · 3 saat"). Bot line plus menu:
  "Birini iptal et…" / "Başka bir gün…" / "Haftaya bak". Tap an entry:
  "Bu seferlik iptal" / "Saati değişti…" / "Programdan çıkar".
- **Clash, without red:** the two entries share one slot joined by "ve" with
  a quiet "çakışıyor"; in the rail they sit side by side with a warm edge;
  the sentence says it once: "17:00'de iki şey üst üste." Opening it, the bot
  asks "Hangisine gidiyorsun?" and the other one is cancelled for that day.
- **Self-chosen blocks differ from classes.** A class is shape: it passes;
  only an occurrence can be cancelled. "19:00 Coffs'ta çalış" is a timed
  thing: only in the flow (mark, time prefix), movable by proposal, never on
  the line but counted as busy. Full rule: `timed_things.md`.
- **Other days without a grid.** Day stacks in Coming carry their shape in
  the title: "Pazartesi · 4 · dersler 09–15". Opened, the shape line comes
  first, then the things. "Haftaya bak" turns the rail pop into seven
  sentences, one per day: "Pzt · dersler 09–15, akşam boş", "Sal · bütün gün
  boş". Words, never bars or empty lines.
- **Entering the schedule by talking** (on first launch, or any time):
  - Sen: "Pazartesi ve çarşamba 9'dan 12'ye calculus var, her hafta."
  - Understood row: "Calculus · Pzt, Çar · 09:00–12:00 · her hafta"
  - Bot: "Ders programına koydum. Başka ders var mı?" → "Var, söyleyeyim" /
    "Bu kadar"
  Entries repeat until told otherwise ("dersler bitti", "bu hafta tatil").
- **Cancelling one occurrence:** "yarınki fizik iptal" → the bot flies to
  tomorrow's day stack, opens it, the entry settles into "Fizik · iptal" and
  the free stretch grows. If spread work exists it offers once: "Yarın
  10–12 boş kaldı. Oraya bir şey koyayım mı?"
- **Free time in planning.** Free time = day minus routines, appointments
  (plus 30 minutes to get there), timed things and sleep (00–08 unless said
  otherwise). Shares stay per day, not
  per hour. When proposing, the bot opens the rail and the share lands inside
  the free stretch it uses, marked as a proposal ("14:00–17:00 · Literatür
  özeti · 3 saat"). For a week plan it opens "Haftaya bak" and the share
  appears in each day's sentence ("Pzt · akşam 3 saat"). Menu: "Olur" /
  "Başka gün" / "Daha az".

## Why not the others

- A alone: right object, wrong place; moved into the header, reads from now.
- B: one sentence cannot hold seven classes or a clash.
- C: mixes shape and load (P1); the flow becomes a timeline.
- D: a shape seen only when the bot wants breaks trust.
- E: fine as an accent, useless as the carrier of times.

## Hard cases

1. **28 class hours a week.** Gathering keeps the line one row; "Şimdi"
   keeps the next class findable. Gaps under an hour are not called free.
2. **A week with no classes.** No lines anywhere, the home stays calm. Break:
   the planner would fill whole days. Fix: a day's planned work has a soft
   cap (about 5 hours) unless the user asks for more.
3. **Class cancelled at 08:55.** "Dersim iptal oldu" means the next entry;
   the bot does not ask unless two start together. The 09:00 reminder is
   withdrawn. Nothing is re-planned silently; one offer, as above.
4. **20 hours of project, week nearly full.** The bot counts free stretches
   before the deadline and says it plainly: "20 saat lazım, Cuma'ya kadar 11
   saat boşluk var." → "Yetiştiğim kadar" / "Yeni tarih" / "Bırak" (the
   existing menu), shown on the week sentences.

## Two weakest points

1. Kinds are read from wording ("var" vs a verb of doing); a wrong reading
   is fixed only after the fact, inside the opened item.
2. Week sentences need fixed patterns or they vary day to day; undesigned.

## One question for the owner

"Her salı spora gidiyorum" becomes a weekly repeating thing, which brings
repeating to-dos into V1. Accept that, or keep them for later?
