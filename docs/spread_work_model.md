# Spread work — the merged model (draft 2)

Merged by the lead from three independent proposals and then revised after
an adversarial critique (`docs/research/spread_work/`). Sources: the five
explored directions (workbench board "Yayılmış iş") and Eren's dictation 4.
Not decided until Eren has tried it.

## The idea

There is only one kind of thing. A thing may have a **measure**: hours if
hours were said, otherwise its steps. A thing with a measure that does not
fit in one day is **spread work**: the bot plans it over days, and on each
of those days you see **today's share** of it, once. A thing with no measure
is never spread.

## On the home

- **A share row.** One row in Today. With steps it is named after the
  current step ("Literatür özeti"; a step that runs on reads "Literatür
  özeti · 2. gün"). Its small second line always starts from the work and
  today: "Dönem projesi · bugün 3 saat" or "Dönem projesi · bugünkü adım".
- **Pinned work.** A work planned over three or more days is pinned at the
  top of Today from the day it is captured until it ends. That is decided
  once; it does not come and go. The card shows the title, a thin band of
  its days (filled where done, today marked; no numbers, not a touch
  target) and, on days that have one, today's share row inside it. On a day
  without a share the card is quiet and has no mark.
- **One card at most.** If two big works overlap, the one whose deadline is
  nearer is pinned; the other shows as a share row.
- **Once only.** A work appears in one place. A work that is not pinned
  lives in the "Teslimler" stack on days it has no share.
- **The mark is on the share, never on the card's title.**
- **After the mark** the share goes quiet where it stands and says only what
  comes next ("yarın 4 saat"; on the last one, nothing). No status
  sentence, no counter, no praise.
- **A thing with no measure** ("Sınava çalış", exam in ten days) sits in
  "Teslimler"; from three days before its date it stays quietly in Today
  every day. Its mark means done.

## The mark

The mark closes what its row says: a small thing, or **today's** share. The
row's second line always contains "bugün" when it is a share, so the two
cannot be confused. The whole work ends when its last share closes (the row
then reads "son kısım") or from inside the opened work.

## Opening

Tap always opens, also on a closed row. The work pops open with the bot
beside it and explains itself in words: "20 saatlik iş. 6 saati bitti.
Beş güne böldüm, Cuma'ya sığıyor." It shows the band with each day's size
("3 sa · 4 sa · 2 sa · 2 sa · 3 sa") and the steps.

The bot's menu, when today's share is open:
- **Bitti** — closes today's share.
- **Daha az yaptım…** → the work's own unit ("½ saat" / "1 saat" /
  "2 saat", or the steps to tick). Closes today; the rest is moved.
- **Bugün değil** — today's share moves to later days.
- **Bütün iş…** → **Hepsi bitti** / **Bırak**.

When today's share is already closed, the bot asks first:
"Bugünkü kısım kapandı. Hepsi mi bitti?" → **Hepsi bitti** /
**Biraz daha yaptım…** / **Geri aç**. (So finishing early is one tap away
from the closed row, and reopening never happens by accident.)

Everything can be said instead of chosen.

## What the bot decides, and shows

- **The measure,** from what was said at capture. It never asks at capture:
  unloading is not interrupted. Inside the opened work it may offer "Ne
  kadar sürer sence?"; "Bilmiyorum" changes nothing.
- **The plan,** by free time per day. A share is never smaller than half an
  hour or one step. With two big works it fills the nearer deadline first
  and asks only if both do not fit.
- **Moving effort.** What was not done goes to the lightest remaining days
  first; what was done beyond the plan comes off the farthest days first.
- **Every move is shown.** Changes made while you were away (an untouched
  share at the end of a day, several missed days) are not applied silently:
  the next time the work is on screen the bot shows the move on the band
  and says one line ("Dünkü 3 saati Pazartesi ve Salı'ya böldüm.").
- **When the plan no longer fits,** the bot says so once, plainly, the
  first time you open the app: "Projeden 14 saat kaldı, teslim yarın." →
  **Yetiştiğim kadar** / **Yeni tarih** / **Bırak**. The same menu serves
  the day before a deadline with a lot left, and a last share that was only
  partly done.
- **The deadline passed.** Stated plainly: **Bitti** / **Yeni tarih** /
  **Tarihsiz kalsın** / **Bırak**.

## Where each explored direction went

| Direction | Kept | Left out |
|---|---|---|
| A Pay | Only today's share in Today; the mark closes only that | The same work in two places |
| B Kalıcı kart | Big work pinned, steadily, going quiet after today | A mark on the whole-work title; more than one card |
| C Saat | Hours as a measure; saying how much, inside the menu | A meter and amount buttons on the home |
| D Adımlar | The share is named after its step | Steps as the only measure when hours exist |
| E Şerit | The band as the picture of the plan and of every move | The band as its own row and as a touch target |

## Still weak

1. The bot can guess the measure wrong; it stays wrong until corrected.
2. "Three or more days" is a threshold chosen by feel.
3. A share named after a step can still be read as "this step is done"
   when only today's part of it is; the "2. gün" suffix is the only guard.
