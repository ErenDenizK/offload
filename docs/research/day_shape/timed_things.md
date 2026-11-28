# Things with a clock time — one rule

Feeling served: where must I be, when am I busy, what must I do — at a
glance, never asked to sort.

Trace (five ways, three seats):
- A. All timed entries on the shape line: sport would only pass, never be done.
- B. Fixed things faint behind the flow: right meaning (faint = busy), but a
  layer behind a list maps time to height, which is a timeline.
- C. All timed entries in the flow: classes become to-dos (P1).
- D. He tags each kind: organizing at capture.
- E. Two lines, "must be" and "busy": too much header.
Merged: B's meaning on A's line; the flow for what he does.

## The rule: who holds the time?

If the world holds the time (a timetable, a doctor, a friend, an exam), it is
**shape**: it passes. If he holds it ("gideceğim", "çalışacağım"), it is a
**thing**: he does it, and it has a mark.

| Kind | Example | Where | Mark | Bot may move |
|---|---|---|---|---|
| **Routine** (repeats, passes) | Calculus Pzt 09–12 | shape line, **faint** | no | never |
| **Appointment** (one-off, must be there) | 15:30 Diş hekimi | shape line, **bright**, with a reminder | no | never |
| **Timed thing** (he chose a time to do it) | 19:00 Spor | flow, with the time as a prefix | yes | it may propose; always asks |

How the bot tells them apart, without asking:
- "…var" ("dersim var", "randevum var", "sınavım var") → shape.
- A first-person verb of doing → thing.
- "Her hafta" / "her salı" → repeats.
- Unclear ("yarın 7'de koşu") → thing, because a thing wrongly marked can be
  dropped with one tap, but a to-do wrongly made shape passes and is lost.

Correcting is offered inside the opened item, never asked at capture:
"Sadece geçsin" / "Yapılacak iş olsun".

**Faint and bright** are the shape line's only grammar:
- Faint answers "when am I busy": "Fizik 10–12".
- Bright answers "where must I be": "15:30 Diş hekimi".
- Timed things are not on the line, but free-stretch phrases count them.
- The background light may dim during a routine, as an accent only.

**Busy for planning:** routines, appointments (plus 30 minutes to get
there), timed things, sleep. The bot plans only the rest.

**Tap:**
- A routine in the rail: "Bu seferlik yok" / "Saati değişti…" /
  "Programdan çıkar".
- An appointment: "İptal oldu" / "Saati değişti…" / "Hazırlık ekle".
- A timed thing opens like any thing, with "Saatini değiştir" added to its
  menu.

**Repeating timed things do not roll over.** Unticked, Tuesday's sport
settles quietly at day end ("geçti"); next Tuesday brings it again.

## Edge cases

- **Sport every Tuesday.** "Her salı 18'de spora gidiyorum" is a repeating
  timed thing in the flow, as Eren said. "Salı 18'de pilates dersim var" is
  a routine. Both readings are honest, and one tap switches between them.
- **"19:00 Coffs'ta çalış" for a project.** Not a new thing: today's share
  gets a time and place, "19:00 · Literatür özeti" over "Dönem projesi ·
  bugün 3 saat · Coffs". If the share moves days, the bot drops the time and
  says so.
- **Skipping a class.** "Bugün fiziğe gitmiyorum" cancels one occurrence:
  "Fizik · bugün yok". No judgement; the free stretch grows.
- **Doctor.** Appointment: bright, reminded, named in day stack titles ahead.
- **Birthday dinner.** Appointment: "20:00 Doğum günü yemeği". "Hediye
  almam lazım" is a separate thing on an earlier day.
- **Exam.** Appointment, never in the flow. Studying for it is a thing in
  "Teslimler", due at the exam's time.

## Hard cases

1. **"15:00 vergi dairesine gideceğim."** He must be there, but he does it:
   a timed thing with a mark. That holds; an errand is load.
2. **Sport plus three classes.** Line: "Okul 09–15" (faint), "15:00–18:00
   boş". Flow: "18:00 Spor".
3. **"Pazartesi 9'da calculus", no verb.** The default would make it a
   thing. Fix: a name already in the schedule overrides the default.
4. **The bot wants a timed slot.** It only proposes: "Sporu 20:00'ye alayım
   mı?" → "Olur" / "Kalsın". Shape is never in its options.
