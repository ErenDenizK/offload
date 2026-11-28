# Spread work — proposal: the logic underneath

## 1. The model

There is one kind of object: the **thing**. Every thing stores:
- **title**, optional **due**;
- **amount**: what it takes, in one unit. Hours if any were said. Otherwise
  its steps. Otherwise 1 (the thing itself);
- optional **steps**: an ordered list of names, each with its share of the amount;
- **plan**: day → amount;
- **log**: dated touches (did x, not today, done, dropped);
- **state**: open, done or dropped.

Everything else is derived:
- **today's share** = plan[today];
- **left** = amount − what the log says was done;
- **the last share** = the latest planned day.

"Done" can be said about two things only:
- **today's share**: what I meant to do with this today is behind me;
- **the work**: it is over.

**Invariant:** an open thing always has exactly one last share, and closing
the last share ends the work. A tiny thing has one share, so that share is
also its last one.

## 2. The rules

- **The mark closes today's share.** That is its only meaning, at every
  size. When nothing is left after today, closing the share ends the work. So
  for a shower the mark means "done", and for the project it means "today is
  behind me".
- **Tap opens the thing**, never a share. The bot's menu always has the
  same three parts:
  - **Bitti**: ends the work. The label is derived. It reads "Bitti" when
    today's share is the last one and "Hepsi bitti" when shares remain.
  - **Bugün değil**: moves today's share.
  - **Bırak**: drops the work.
- **Partial effort** is never a menu line. Inside the opened thing, today's
  part of the day band has a handle; you pull it back to what you did.
  With steps, you tick the steps you did. You can also just say it.
- **Redistribution:** what was not done today goes to the remaining planned
  days before the due date, lightest day first. Work done beyond the plan
  comes off later days, farthest day first. The last share never drops below
  ½ hour or one step. If a day would go past its free time, the bot shows the
  change and asks "Olur mu?".
- **End of day:** a share nobody touched counts as Bugün değil.

## 3. How the form is derived

- **A work appears exactly once on the home.**
  - With a share today, it is in Today.
  - Without one, it sits in Teslimler or in a day stack.
- **The line's title:**
  - when the work has steps, it is the step that today's share falls in
    ("Literatür özeti"), with the work's name small underneath
    ("Dönem projesi · bugün 3 saat");
  - otherwise it is the work's own title.
- **Pinned:** a work planned on three or more remaining days stays in Today
  every day until it ends. It shows a thin band of its days.
  - On a day without a share it has no mark.
  - After its mark is closed it goes quiet. Its small line looks forward
    ("yarın 4 saat") and never back.
- **Unpinned shares** settle into the done form and leave when the day closes.
- **Inside the opened thing:**
  - the band shows when there are two or more days;
  - the handle shows when there are hours;
  - the step list shows when there are steps.

## 4. Edge cases

- **Partial effort:** pull the handle. The rest is redistributed.
- **Overrun:** later days shrink. The last share stays.
- **Skipping today:** Bugün değil. It is redistributed.
- **Several missed days:** each one counts as Bugün değil. When the plan no
  longer fits before the due date, the bot says it once ("Cumaya sığmıyor")
  and offers "Yeni tarih", "Daha az" and "Bırak".
- **Finishing early:** Hepsi bitti.
- **Dropping:** Bırak, from the opened thing.
- **Undo:** every touch is one log entry. Undoing it restores the state from
  before that touch, including any redistribution. While the done form is
  on screen, tap it. Later, say "geri al".
- **Steps, no hours:** the amount is the steps. A share is the steps planned
  for that day.
- **Hours, no steps:** the line shows the work's title with "bugün 3 saat".
- **Neither:** the amount is 1. It is a tiny thing.
- **A full day:** redistribution never fills a day past its free time
  without asking "Olur mu?".
- **The deadline passes:** the existing passed-deadline menu ("Yeni tarih",
  "Tarihsiz kalsın", "Bırak").
- **The last share:** its mark ends the work, and its menu says "Bitti".
- **A step that spans days:** the same invariant applied to the step. It
  ticks on its own last share. Before that the line reads "Veri temizliği ·
  2. gün".

## 5. Taken and left out

- **A, Pay.** Taken: a share line in Today whose mark closes only today.
  Left out: the work appearing twice.
- **B, Kalıcı kart.** Taken: a big work stays and goes quiet after today.
  Left out: a card for every spread work, which weighs too much on small ones.
- **C, Saat.** Taken: hours as an amount, so partial and extra work are
  natural. Left out: amount buttons on the home and having no mark.
- **D, Adımlar.** Taken: the share is named after its step. Left out:
  ignoring hours when hours exist.
- **E, Şerit.** Taken: the day band, inside the opened thing and small on
  pinned lines. Left out: a separate band above the list with no mark.

## 6. The two weakest points

1. **On a pinned line the mark still closes only today**, while the line
   stands for the whole work. B's risk of reading it as "the work is done" is
   softened (the forward-looking line, the label "Hepsi bitti") but it does
   not disappear.
2. **"Three or more days" is an arbitrary threshold.** A 10-hour work spread
   over two days is not pinned, even though it may feel bigger than a light
   work spread over four days.
