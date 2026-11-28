# Spread work — the merged model (draft 1)

Merged by the lead from three independent proposals
(`docs/research/spread_work/proposal_{feel,logic,bot}.md`), the five explored
directions (workbench board "Yayılmış iş") and Eren's dictation 4. Not
decided until Eren has tried it.

## The idea in one paragraph

There is only one kind of thing. Every thing has an **amount** in one unit:
hours if hours were said, otherwise its steps, otherwise 1. A thing whose
amount fits in one day is an ordinary thing. A thing whose amount is planned
over several days is spread work. On any day you see **today's share** of
it, once, and the mark closes that share. Nothing else about it needs to be
understood on the home.

## What you see on the home

- **A share row.** One row in Today, named after the current step when the
  work has steps ("Literatür özeti"), with a small second line that names the
  work and today's size ("Dönem projesi · bugün 3 saat"; "2/3 adım" for a
  work measured in steps; "bugün biraz" for a work with no measure).
- **Big work is pinned.** When the remaining plan covers three or more days,
  the work sits at the top of Today as a card: the work's title, a thin band
  of its days (filled where done, today marked; no numbers, not a touch
  target), and inside the card today's share row. The mark belongs to the
  share row, never to the card's title, so it cannot be read as "the whole
  work is done".
- **Once only.** A work appears in exactly one place. On a day it has no
  share it lives in the "Teslimler" stack; on a day it has one, it is not
  listed there again.
- **After the mark** the share goes quiet where it stands and says only what
  comes next ("yarın 4 saat"). No status sentence, no counter, no praise.
- **The last share** reads "son kısım". Closing it closes the work.

## One rule for the mark

The mark closes today's share. For a small thing the share is the whole
thing, so the mark means done. For spread work it means today is behind you.
The whole work ends only when its last share closes or from inside the
opened work.

## Opening the work

It pops open from its place with the bot beside it. It explains itself in
words ("20 saatlik iş. 6 saati bitti. Cuma'ya kadar beş güne böldüm."),
shows the band with each day's size ("3 sa · 4 sa · 2 sa · 2 sa · 3 sa") and
the steps. The bot's menu always has the same four parts:

- **Bitti** — closes today's share (reads "Hepsi bitti" on the last share).
- **Bir kısmını yaptım…** — opens into the work's own unit: hour parts
  ("½ saat" / "1 saat" / "2 saat") or the step list. It closes today; the
  rest is redistributed. It also takes more than planned. Absent when the
  work has no measure.
- **Bugün değil** — today's share moves to later days; no guilt.
- **Bütün iş…** → **Hepsi bitti** / **Bırak**.

Everything can also be said instead of chosen ("bir saat yaptım", "bunu
bugün yapmayacağım", "proje bitti", "vazgeçtim").

## What the bot decides

- **The unit,** from what was said at capture. Hours said: hours. Parts
  said: steps. Both: steps name the share, hours size it. Nothing said and
  the deadline is three or more days away: one question, "Ne kadar sürer
  sence?" → "Bir akşamlık" / "Birkaç gün" / "Bir hafta gibi" /
  "Bilmiyorum".
- **The plan,** by free time per day.
- **Redistribution.** What was not done goes to the lightest remaining days
  first. What was done beyond the plan comes off the farthest days first.
  The bot shows every change on the band (sizes travel between days) and
  says one line ("Kalan 2 saati Pazartesi ve Salı'ya böldüm."). If a day
  would exceed its free time it asks "Olur mu?".
- **End of day.** An untouched share counts as "Bugün değil", silently.
- **Several missed days.** Today's share is recalculated quietly. If the
  plan no longer fits before the deadline: one question, "Günleri uzatayım
  mı, tarihi mi konuşalım?".
- **The deadline passed.** Stated plainly; menu "Bitti" / "Yeni tarih" /
  "Tarihsiz kalsın" / "Bırak".

## Where each explored direction went

| Direction | Kept | Left out |
|---|---|---|
| A Pay | Only today's share is in Today; the mark closes only that | The same work in two places |
| B Kalıcı kart | Big work pinned on top, going quiet after today | A card that stays loud; a mark on the whole-work title |
| C Saat | Hours as a unit; logging part of the effort | A meter and amount buttons on the home |
| D Adımlar | The share is named after its step | Steps as the only unit when hours exist |
| E Şerit | The band as the picture of the plan and of redistribution | The band as a separate row and as a touch target |

## Known weak points

1. Logging part of the effort closes today; doing more that evening means
   bringing the done share back with a tap.
2. "Three or more days" is a threshold; a work may become pinned or unpinned
   as the plan changes. The bot must make that change visibly.
3. The bot can guess the unit wrong; it stays wrong until corrected by voice.
