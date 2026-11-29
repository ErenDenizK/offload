# İskelet — the shared structure (v1)

One structure for Offload, merged from Eren's two whiteboard dictations
(`docs/eren/`) and decision log sections 20–22. Visual directions dress this
skeleton; they do not invent their own structure. The skeleton decides what
exists, where it lives, what a touch does and in which order things happen.
A theme decides material, light, type, sizes within bounds, edges, depth,
motion character and the bot's form.

Everything below is a proposal until Eren has tried it.

## Type on the home's rows

Two sizes only: every row title (thing, share, stack, pinned work, closed
form) at the body size, every detail line at the small size. A larger size
needs a reason the eye can read; on the rows there is none. The header
(date, sentence, sub line) is not a row.

## One primitive for grouping: the stack

A **stack** is several things gathered into one line, like notifications
that arrived together: a title, a count, and a hint of what is inside. Tap:
it opens in place and the things spread out below its title; tap the title
again: they gather back. Gathering and spreading are real motions of the
things themselves (they travel into / out of the stack), never a fade.
The stack is one container with one plate: closed it is the title's plate,
open it grows to hold its things; container, things and chevron move on one
spring. No left rail (Eren rejected it). The final form is being studied
separately (round 4, track B).

Everything that groups is a stack:
- by meaning, made by the bot: "Ev · 3", "Okul · 2", "Alışveriş · 2";
- by day, for later days: "Yarın · 3", "Pazartesi · 4";
- the steps of one work (the work is the title, its steps are inside).

There are no tabs, no folders, no drawers, no trays and no separate corner
for things without a time.

## Home: one flow

Top to bottom:
1. **Empty top.** The top third carries no text. The background lives there.
2. **Overview.** Date; one sentence ("Bugün beş şey sende."); one sub line
   ("Yedi şey daha bende.").
3. **The shape of the day.** One compact line of today's fixed-time entries
   ("17:00 Grup toplantısı · 19:00 Coffs"). Tap: it opens in place into the
   day's rail (entries in clock order, a "now" mark, free stretches named).
   Fixed entries are never things; they are not ticked, they pass.
4. **Today.** Things planned or due today, in one flow:
   - a **work** (has a deadline, a description or steps): a larger form;
   - a **share** of spread work: named after its next step when it has one
     ("Literatür özeti" with small "Dönem projesi · bugün 3 saat");
   - **small things**, alone or in meaning stacks;
   - **things with no date** are not set aside: the bot keeps one or two of
     them in today's flow, visibly quieter, and the rest sit in a stack
     "Bekleyenler · n" in the same flow.
5. **Coming.** Deadlines as one stack "Teslimler · n" (inside: nearest
   first, each with a countdown), then later days as day stacks.
6. **The past.** One quiet last line ("Dün dört şey kapandı"). Tap: a pop
   with earlier days as stacks, a week at a time. It never grows the home.
7. **Floating bot,** bottom right. No bar, no line; the flow fades out
   softly beneath it. Nothing else lives at the bottom.

Density adapts by stacking, not by scrolling: with a packed week more things
are stacked and the home stays near one and a half screens. A **full day**
(more than six things on you today) is not made fuller: the bot then pulls
nothing quiet into today (undated picks stay in "Bekleyenler", deadlines
three days out stay in "Teslimler"), and later days fold to one line each.
The header never moves with the load: it sits where it sits on a light day
(Eren, dictation 13; the full day is then about 1.7 screens). "Bugün" and "Önümüzde" both carry a
quiet label. (core pass 1)

## Touch grammar

- **The mark** at the left of a row closes what the row says: a small thing,
  or today's share of a work (see `docs/spread_work_model.md`, which this
  spec follows for every work that has hours or steps). Closed rows settle
  into a quiet done form in place.
- **Tap always opens, also on a closed row.** There the bot offers "Geri aç"
  (and, for a share, "Hepsi bitti" / "Biraz daha yaptım…"). "Geri aç" is not
  an undo: it reopens what the row says is closed, every time; hours you said
  you did beyond today's share stay logged.
- **Quiet open is never confused with done:** every open thing keeps a plate
  (a quiet one a fainter plate, same title weight); only closed forms lose it.
  Done: the dot filled in full colour. Dropped: a dash, the title struck once.
- **Tap a thing:** it pops open from its place, the home behind blurs, and
  the bot comes beside it. The opened thing explains itself in words (what
  it is, when, why it is here today, how far along), shows the share bar if
  the work is spread, and its steps.
- **The bot speaks first** in the opened thing: one short line and a choice
  menu with the changes that make sense for this thing. No buttons anywhere
  else. The menu arrives with the card (actionable within about 450 ms of
  the tap); the bot's words and its travel run beside it, never before it.
  The opened thing never scrolls on its own; when it would not fit with its
  menu it is laid out short (first two explain rows, steps' count) with
  "Ayrıntılar" to open it fully.
- **Tap the stack title:** open / gather.
- **Tap the bot:** talk (see below).
- No long-press is required for anything. (Hold-to-talk on a thing may be
  added later as a shortcut.)

## The choice menu

One bubble split into parts: outer corners round, inner joins flat. Parts
are stacked vertically. Choosing a part that needs more opens the next step
in the same bubble (the chosen part stays as a small header, the new parts
grow beneath it): "Bugün değil" → "Yarına" / "Bir gün seç" / "Sonra"
("Sonra", i.e. undated, only for a thing without a deadline).
A back step is always possible by tapping the header part. Under the menu a
quiet line "ya da söyle"; tapping the bot there lets you say or type your
own answer.

Menus by kind:
- small thing: "Bitti" / "Bugün değil" / "Bırak"
- today's share (hours or steps): "Bitti" / "Daha az yaptım…" /
  "Bugün değil" / "Bütün iş…" → "Hepsi bitti" / "Bırak"
- a closed share: "Hepsi bitti" / "Biraz daha yaptım…" / "Geri aç"
- a closed small thing: "Geri aç"
- a plan that no longer fits: "Yetiştiğim kadar" / "Yeni tarih" / "Bırak"
- a deadline that has passed: "Bitti" / "Yeni tarih" / "Tarihsiz kalsın" /
  "Bırak"

Three endings only: **Bitti** (done), **Bugün değil** (not today, no guilt),
**Bırak** (dropped; shown as a different quiet form from done).

## Steps

Steps are simple and never mean two things:
- On the home, a work with steps shows as today's share, named after its
  current step, with a small line naming the work.
- Inside the opened work, steps are a short list; each has the same left
  mark; ticking the last one closes the work.
- A work planned over three or more days is pinned at the top of Today
  until it ends: title, a thin band of days, and today's share inside it.
  At most one pinned card.
- A step is not itself a thing: it cannot be opened, moved or dropped.

## Talking

- **Tap the bot.** The stage comes forward over the home, which stays visibly
  there, blurred and dimmed, in every phase; the app never changes form or
  goes to another page (Eren, dictation 13). The stage is airy, and
  the bot travels with it to the top left, level with the first line.
- **It listens for a short moment** (about 2 s, shown calmly).
  - If you speak, words appear in lyric style and it keeps listening. Tap
    the bot to finish, or it finishes on a long silence.
  - If you say nothing, it understands you are reading: it settles into a
    waiting state. The last few exchanges (what you said, what it did) fade
    in above, by day, and two small quiet controls appear in thumb reach:
    keyboard and talk. The screen never says something the app is not doing:
    the microphone is off here and the bot says so ("Dinlemeyi durdurdum.
    Mikrofona dokun ya da yaz."); the talk control is lit only while it really
    listens. The exchanges are most of the stage and scroll over their whole
    area; the bot and its line are the last item of that flow, so scrolling
    up pushes the bot down to the bottom strip. (Whether the microphone stays
    live while waiting, and how the stage closes, are Eren's to decide.)
- **Typing** writes directly into the lyric area, in the same type. There is
  no separate text field.
- **Caught meaning** is marked with one continuous line under the whole
  block of meaning ("Kargoyu aldım, faturayı da ödedim"), drawn once the
  block is complete; never word by word.
- **After you finish:** calm thinking (1.3–1.8 s), then the understood
  things as equal rows and one short sentence from the bot. Then the stage
  closes and the bot places each thing on the home: it travels there (about
  0.8 s a thing, top to bottom, five at most; the rest leave the bot together),
  opens a stack itself when the place is inside one and leaves it open, and
  lets the thing land. The tour ends where the placed things are; each glows
  softly in its colour for a few seconds. The whole tour stays near five
  seconds. Any tap or scroll finishes it at once and then does what it meant.
- **A question from the bot** uses the same choice menu, on the stage.

## What a theme may and may not change

A theme may change: every color; the background (a living material with
light, drawn in a canvas or with CSS); typefaces, weights and the type scale
within ±15% of the base sizes; spacing rhythm within the given gutters;
corner and edge language; how depth and blur look; every duration within
the allowed ranges and every easing; the form, face and states of the bot;
the look of the mark, the done form, the highlight and the menu.

A theme may not change: what exists and in which order; what a touch does;
the three endings; the stack primitive; the stage sequence; the copy.

## Motion rules (structure level)

- Nothing appears, disappears, opens or reorders without a visible cause:
  the finger, or the bot visibly doing it.
- Every change travels from where it was to where it goes.
- Ranges a theme chooses within: frequent actions 180–360 ms; pop open
  260–420 ms; stack spread/gather 280–480 ms; bot travel 500–800 ms;
  word arrival 160–320 ms; thinking 1.3–1.8 s.
- Everything is interruptible; a second tap during a motion never breaks
  state and is never dropped: state is committed at once, presentation
  catches up (springs keep their velocity when retargeted, see
  `THEME_API.md` §6). Reduced motion: cross-fades only, same order of events.
- Test controls (and the prototype's stand-in for the voice) sit outside
  the phone, in the shell.

## The bot and sound (core pass 2)

- One creature with two fixed eye strokes, five designs (Çakıl, Damla, Fener,
  Bulut, Kor). The owner chooses form and colour; eyes, motion and personality
  stay. A theme sets the default design and may draw its own.
- Five sounds only, at contact moments, never with speech: Bitti, a whole work
  ending, Bırak, listening opening, and "held" at the end of a placing. All
  else is silent; a reward is weight, never praise.
- At the end of a placing the bot's line names where things went ("İkisi
  bugünde, biri Ev'de, ikisi Teslimlerde."), or the count when more than three
  places. Provisional copy for Eren.

## Core pass 5: the one version's structure

- **Areas.** Every thing belongs to an area (Okul, Resmi işler, Ev, İş, Kendim,
  Sosyal). The area gives the mark's shape and colour, and its name opens the
  row's detail line in the area's colour (left out inside a group whose things
  share one area). Marks have five states: open, done, undated, dropped, and
  today's share closed (the tick bead).
- **Deadlines.** The calendar leaf (weekday, day of month) sits on every thing
  with a deadline, and only there, with the time or the days left beside it.
  The "Teslimler" stack is gone from the lower page: deadlines are a strip near
  the top, under the day line and above "Bugün": equal cards (leaf, time,
  name, area), two and a half visible, slid card by card. A tap on a card opens
  that thing as usual; the strip's label or its end card opens the overview,
  all deadlines as a calendar list by day, coming forward over the blurred
  home; closing returns it to the strip. No deadlines: one quiet line.
- **Groups.** Closed: one header row, a pile of three marks (one in front, one
  up-right, one back-left), the name, the count. No chevron, no preview; the
  layers behind it darker and narrower. Open, the things are pieces by a
  measured rule: a name that fits one line in a square is a square (mark above,
  title on a fixed bottom line), else a row; sub-lines only on rows. Density:
  3 or fewer full rows; 4–8 half rows where they fit; 9 or more squares where
  they fit; fitting pieces first. Every change of form is a morph of the same
  element.
- **Works with shares.** Today's share is the object in front; the whole work
  is a narrower, darker backing above it with a thin segmented line (one
  segment per day, as long as its hours) and the leaf. A tap on the backing
  grows it into the week graph: the segments become the columns (real
  heights), the numbers on one line under the columns beside the day labels;
  done, today and remaining in different colours. Tap again folds it back from
  wherever it is. No "behind plan" display, no step-task form.
- **No chevron or arrow on anything that opens** (groups, the day line, a
  pop's "Ayrıntılar", the overview).

## Core pass 6a/6b: the day line, the first screen, the week ahead

- **Header.** One fixed y for every load: the top room is 29 % of the screen (6b 23 %; pass 9: still too
  high), light or full. Prototype: "Başlık" in the tool strip steps 23 / 29 / 35 %.
- **Day line** (6b, D22-08/14). Closed: the plain sentence of the first skeleton, "17:00 Grup
  toplantısı · 19:00 Coffs": bold time, name, a middle dot between things; no beads, no string, nothing
  trailing. A tap sends each piece from its place in the sentence to its row (time at the left edge, name
  at the second edge, the length after the name), each on its own spring with a small stagger from the
  top; the rows only the day has (Şimdi, "2 sa boş", "sonrası boş") come in at their rows. A second tap
  sends them back from wherever each is. A sentence that does not fit drops later names, then folds the
  later things into "+k"; never dots.
- **Work** (6b/8, D22-10, message 27): closed, one low plate: the title over a short progress line on the
  left, the leaf beside both on the right. Open, the week graph is compact (columns 6–22 px, one tight label
  line) and today's share under it turns its top corners squarer, so it reads as attached; round again on
  close.
- **Groups** (8): the plates behind a closed group slide up under the front plate as it opens (riding the
  body's bottom edge) and come back out as it closes; no fade, no swap.
- **Waiting marks** (8): the same filled mark at the same optical size, quieter; never an outline.
- **An opened work** whose share would sit in the lower fade is carried up by the scroll spring; a finger
  or a wheel takes the scroll back at once.
- **Strip cards** are 100 px: leaf, time and area in the top row, the name (up to two lines) below.
- **The day bar** (pass 9, message 28; deadlines2 "Sıra"): the strip and its bar share one plate. Under the
  cards, nine days (Bgn, Paz, Pzt …), a dot in its colour under each day with a deadline, and one window
  around the days the two visible cards cover; the window slides and resizes with the strip's own spring. A
  day with a deadline is a button: it slides the strip to that deadline. The bar is itself a slider (pass 10a):
  it holds as many days as the deadlines reach, scrolls so the window stays in view, and a drag on it moves
  the window across days and the strip with it (one shared position, two views; momentum, card snaps).
- **Overview close** fades back over the strip.
- **A pop closing under a new tap** fades where it is instead of travelling on to a place the home no
  longer has (6b, D22-09: the dark slab).
- **Highlight**: A (Aydınlık zemin) only; no underline anywhere (D22-07).

## Pops: design A (pass 8, sketches/pops)

- The touched row itself comes forward as the head: same mark, title, detail line and place (a strip card
  or a square piece becomes the row form as it comes). The home blurs behind it; the row's depth grows (it
  lifts forward a few px). A share of a work carries its band and one line (done · today · due) under it.
- Then the bot says the facts once, in one sentence (facts dim, the request strong on its own line), the
  choices (48 px cream parts), and "ya da söyle", all on the text line x 60 beside the mark axis x 38;
  spacing 4 / 8 / 12 / 16; type 16 / 13.5. The bot passes under the pop's layer on its way, so it never
  crosses over the choices.
- Sub-menus ("Bir gün seç", "Daha az yaptım…", "Bütün iş…"): the chosen part becomes a quiet head in place;
  a tap on it goes back.
- No close well: a tap on the blurred home or on the thing closes. Closing is the exact reverse of opening
  on the same spring, from any point: the card returns into its row and hands over to it at rest.
- The head is the touched element in the shape it has (pass 9): a share attached under an open work
  detaches as it lifts (its squared top corners morph to the card's on the pop spring, the work stays) and
  re-attaches on the way back. The sentence and choices travel with the card.
- Corners: every shape that comes forward or changes form morphs its corners on its own spring (rows 18, strip
  cards 16, pieces 12, attached share top 8, pop cards 18 / 26, the strip plate 26); a clip always uses the
  element's corners of that frame.
- Outcomes show on the row: Bitti → the done form (tick, quiet title, "bitti"); Bırak → the dropped form
  (a dash, "bıraktın"). The overview and the past (pass 9) have no ✕ either: a tap outside closes, and they
  return into the strip's plate / the past line on the same spring, fading only in the last part.

## Pop motion: one shared element (pass 10a)

Every pop (thing, share, work, strip card, piece, overview, past) comes from what was touched and goes back
to it with one progress on the pop spring: a plate carries the rect, corners and ground from the source's
(measured at the tap, and again at the close, at its target form) to the card's; inside it the source's content
fades out and the card's fades in; the scrim (blur) and the sentence take their opacity from the same progress.
A work's pinned card or strip card opens the work's head. An outcome (Bitti, Bırak) is applied first; the card
then returns into the row's new form. A pop replaced by a new tap stops where it is and fades there.

## The bot's state (pass 10b)

- Its layer follows the scene in one place: under the pop's layer while a pop is open or closing and it is not
  at its slot; on top everywhere else (stage, reduced motion, home).
- Moods hold while their reason holds (attend while a pop is open, wait while the stage waits) and end when it
  goes: every mood but idle and sleep has an owner.
- It sleeps only after five minutes of real quiet on a visible page (no pointer, wheel, scroll, key or voice;
  no pop or stage open); any input wakes it at once. Awake, the eye never stays part-closed.

## One animation language (pass 5)

Everything that opens or changes form (a group, a work, the deadline
overview, a pop, the stage, later the day line) follows one rule:

1. **The same element moves.** Nothing is removed and redrawn: the flow is
   patched by key, so a thing that changes form, size or parent is the same
   element, and it travels and resizes from where it was drawn.
2. **One family of springs.** Position, size, height and turn run on the
   spring runtime (`stack` for structure, `pop` for coming forward, `travel`
   for the bot); a new target keeps the velocity.
3. **Elements follow each other.** A container's size and its children move on
   the same spring at the same time; what sits below follows the container;
   nothing is detached or snaps after the motion.
4. **Coming forward** is one language: the home stays where it is, blurred and
   dimmed, and the thing (pop, overview, stage) grows out of what you touched
   and shrinks back into it.
5. **Interruptible.** A tap mid-motion is an intent, never dropped: the motion
   reverses or retargets from wherever it is.
