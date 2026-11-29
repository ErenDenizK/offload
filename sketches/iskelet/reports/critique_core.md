# Critique of the core: İskelet on "Düz" (round 3, track A)

Judged against `docs/eren/EYE.md`, Eren's dictations 1–12 and `docs/design_brief.md`.
Evidence: fresh frames (`.shots/p-*`, `s-*`, `w-*`, `x360-*`, all refreshed 2026-11-28, zero
console errors), plus my own Playwright probes at 390×780 (scripts in the session scratchpad,
not committed). Numbers below come from those probes unless marked as read from code.

---

## 1. The whole

**First three seconds: no relief yet, mostly nothing.** At 390×780 the date starts at y=226
(29%). What fills that space is a near-black vertical gradient (#161718 → #111213) plus a
radial "pool" at alpha 0.07 and 9/255 grain. On a phone this reads as a page that hasn't
finished loading, not as a living background. EYE says the top third "belongs to the
background" and "the home background moves and means something". Here it belongs to nothing.
Eren's own reason for wanting the space empty was "after we add design to the background
the empty space will feel more meaningful" (dictation 1). The skeleton kept the emptiness and
left out the meaning.

**Where the eye goes.** 1) "Bugün beş şey sende." (32/700, white): correct and the strongest
moment. 2) It drops to the shape line, which looks like body text. 3) It hits the pinned card,
the busiest object on the screen: a gray 15px title, a right-aligned meta, a 4px six-cell
band, then a nested white 17px share title whose meta repeats "Dönem projesi". The eye stalls
here and has to work out which of the two titles is the real one. 4) Then comes a column of
near-identical gray plates.

**Hierarchy and density.** One home viewport uses 12 distinct text styles (size × weight ×
alpha): four grays (1, .7, .47, .27) at 13 and 15px, plus 600 and 620 weights side by side.
The facts a tired person needs are in the weakest style. "23:59", "Pazar geçti", "bugün 3
saat" and "Perşembe'den beri" are all 13px at 47% alpha. Things, stacks and the pinned card
share the same plate (5.5% white, 14/18px radius, one shadow). A closed stack therefore looks
like a two-line thing with a 7px chevron. This repeats what Eren rejected in Mürekkep ("things
don't separate from each other … everything one under another tires") and in Su ("too thin,
too plain").

**Rhythm.** The gaps run shape 20px, today 12px with 8px inside, coming 28px. "Önümüzde" has
a section label and Today has none, so the only label on the page names the less important
section. In the packed load the first screen shows only three of the eight "today" things. The
rest of today and all of "coming" sit below the fold, and the bot covers the row at the fold.

**Length.** The packed home measures 2.01 screens. SPEC says "stays near one and a half
screens". The check in `shoot.js` passes only because its threshold is 2.1.

**Journey home → thing → menu → back.** Tap a row. The card grows from the row (good), the
bot flies from the bottom right, its line types word by word, and only then does the menu
appear. The first menu part exists after **1.38 s**, and the menu settles after **1.83 s**.
During that time nothing in the card can be acted on. For a tall pop (today's share, p-18) the
pop auto-scrolls up on its own, so the title, the kind line and the ✕ leave the screen. The
person reads "Ne: Programlamaya giriş dersinin dönem projesi" cut off at the top. Back: tapping
the scrim works, but tapping another row while the card is still shrinking is silently ignored
(probe: tap during close → scene stays `home`, nothing opens).

**Journey home → stage → placed things.** From the end of speech to an idle home, with one
question in between, the probe measured: think → question 1.5 s, answer → heard 1.25 s, heard
→ placing 3.6 s, **placing 14.3 s for five things**. After the answer the person waits **18 s**.
At the end the home scrolls back to the top. Of the five placed things, three are inside
gathered stacks, one is under the bottom fade (y=765) and one is below the fold (y=821).
**None of the five things he just unloaded is visible when the tour ends.** The only trace is
a floating line, "Beşini yerleştirdim.", with no backing, written over the Ev row (s-12).

---

## 2. Components

Each item gives the strongest point and the weakest point. "He sees → he concludes" describes
the tired user.

- **Overview sentence.** Strongest: "Bugün beş şey sende. Yedi şey daha bende." states the
  promise in two lines and is the best copy in the app. Weakest: the number can't be checked
  against what he sees. In the packed load it says "sekiz" while today shows 13 rows (eight
  counted, plus quiet rows and Bekleyenler · 3). He counts, gets a different number and stops
  trusting it. `text-wrap:balance` also breaks it as "Bugün sekiz / şey sende." When the count
  changes, the text flashes from opacity .15 to 1 instead of changing with a visible cause.
- **Shape line and rail.** Strongest: fixed entries are a single line ("17:00 Grup toplantısı ·
  19:00 Coffs") and never become things, and the rail names the free stretches ("boş · 2 saat
  40 dakika"). Weakest: closed, it is styled exactly like body text with a 7px, 1.5px-stroke
  chevron. He sees a sentence, not something he can open. Open, it pushes today down by about
  190px, and at 360 width (x360-packed-top) the rail fills the whole screen under the overview
  and no thing is visible.
- **Thing row and mark.** Strongest: a 44px mark target on the left, and the whole rest of the
  row opens the thing. The tag color lives only in the ring. Weakest: the ring is 14–15px with
  a 1.75px stroke, and sand, butter and peach look the same at that size (Sonuç, Burs and the
  Ev rows read as one yellowish color). The same ring also appears where it does nothing: on
  heard rows, on history rows on the stage, and as a filled dot on done rows. He taps the ring
  in the history list, nothing happens, and he concludes the ring is unreliable. That breaks
  "one gesture, one meaning".
- **Pinned card and band.** Strongest: there is a single place for the big work, with today's
  share living inside it, which is the right model. Weakest: "Dönem projesi" appears three
  times (head, the share's meta line, and inside the pop). The band is a 4px unlabeled bar with
  six cells. He reads it as a loading or progress bar and can't tell which cell is today (the
  only cue is a 1px outline). Hair-thin, and EYE calls hair-thin parts unfinished.
- **Share row.** Strongest: it is named after the next step, with the work named in small
  text. Weakest: the urgent fact, due tonight at 23:59, is the last token of a 13px gray meta
  line ("Fizik lab raporu · bugün son kısım · 23:59"). The ring closing a 3-hour share is the
  same ring that closes "Pil al". He sees a low-stakes control on a high-stakes action, taps it
  after doing two hours, and finds no "I did less" path from the closed form (see evening 3).
- **Stacks.** Strongest: spread and gather really travel into and out of the title, and seven
  rapid taps settle cleanly. Weakest: closed, a stack is visually a two-line thing (the
  "plates" under it are 4% and 2.5% white, invisible on a phone). Open, the children are only
  indented 8px, with no container or line tying them to the title. He can't tell where "Ev"
  ends and the next loose row begins (p-09, p-14).
- **The four quiet forms (quiet, soon/due, done, dropped).** Strongest: no red, no badge, and
  done and dropped really use different dots (filled vs dash). Weakest: an open quiet row
  ("Staj maili · Perşembe'den beri") and a done row ("Duş · bitti") are both plate-less gray
  text with a small dot. In p-14 they sit three rows apart and look the same. He concludes Staj
  maili is already done. Dropped text at 27% alpha looks disabled, not "let go". This is
  Eren's Kil complaint again: "market didn't feel like a separate task".
- **Pop card.** Strongest: it opens from its place with a blur behind and the bot beside it,
  exactly as EYE asks. Weakest: the body is a label/value form ("Ne / Ne zaman / Neden bugün /
  Ne kadarı bitti" in an 84px label column; "Ne kadarı bitti" wraps to two lines). It repeats
  itself: in Staj maili, "Ne zaman: Tarihi yok, Perşembe'den beri bekliyor" sits next to
  "Neden bugün: Perşembeden beri bekliyor" (also note the two spellings). Then the bot line
  repeats the "Ne zaman" row a third time ("Bugün üç saat. 17:00 öncesi…" under "Bugün 3 saat.
  Şimdi ile 17:00 arası boş"). He reads the same fact three times and concludes this is a
  record, not a calm hand.
- **Share bar.** Strongest: the hours are proportional cells over the days, today is outlined,
  and redistribution animates in place (flex-grow), so the plan reads in one line. Weakest: the
  labels are 11px; "Paz" (Sunday) and "Pzt" (Monday) sit side by side and a tired eye reads
  both as Monday; 2-hour cells are 22px wide. He concludes Monday has 4 + 2 hours.
- **Steps.** Strongest: steps use the same mark, and ticking the last one closes the work with
  one bot line. Weakest: a spread work shows both counters at once: "6 saati bitti" in the
  explain rows and "Adımlar · 0/3" under the bar. The home share is called "Literatür özeti",
  and the pop shows a step called "Literatür özeti" with its own ring. He ticks the step after
  two hours of reading. The home row then renames itself "Veri temizliği · bugün 3 saat",
  although he hasn't touched data cleaning. This is the subtask confusion Eren named twice
  (dictations 1 and 2).
- **Bot line.** Strongest: short, informal, concrete Turkish ("Kısa bir mail. Bugün olur
  gibi."). Weakest: it types 42 ms per word and blocks the menu until it has finished. On the
  home it floats with no backing over rows ("Pazartesiye koydum, bugünde sessizce duruyor."
  over "Annemi ara", s-31). It can also contradict itself: moved to Monday, and "bugünde
  sessizce duruyor" in the same sentence. He doesn't know whether it moved.
- **Choice menu.** Strongest: one bubble, flat 4px inner joins, outer 20px, a speech-tail
  corner, and the chosen part stays as a back header. This is exactly his drawing. Weakest: it
  arrives last (after 1.4–1.8 s). "ya da söyle" is 13px at 47% alpha under it and he never
  reads it. "Bırak" sits next to "Bugün değil" with no hint that it means "drop". In everyday
  Turkish "bırak" also means "leave it (for now)", and the code's own voice rule maps
  "pazartesiye bırakalım" to a postpone, which shows how close the two senses are. He taps
  "Bırak" meaning "not now" and the thing is dropped.
- **Stage: listening.** Strongest: one tap; the bot travels with the stage to the line;
  "dinliyorum" is quiet. Weakest: after 2.0 s of silence it stops listening, without telling
  him, and switches to waiting. A tired person who needs three seconds to start speaking is
  talking to a screen that no longer listens.
- **Stage: waiting with earlier exchanges.** Strongest: the log really continues the lyric. The
  utterance is in lyric type with the caught underline, then the bot's line with a time, then
  the rows. This is the brief, word for word. Weakest: **it cannot be scrolled by touch.**
  `.o-lyric` (top 10%, bottom 25%, empty in this phase, later in the DOM) lies over
  `.o-stage-past` and takes every pointer and wheel event. `elementFromPoint` at y=100–500
  returns `.o-lyric`, and a wheel at y=200 leaves scrollTop at 272. The only strip that scrolls
  is the 24px between the top of the past list (y=54) and the top of the lyric box (y=78). That
  is the root cause of Eren's "you can only scroll a very small part" (dictation 10), and it is
  not fixed. The bot is not pushed down either: its top stays at 458.6 before and after
  scrolling. Also, the rows look tappable but aren't, and the lower 40% of the screen is empty
  while the history is cramped into the top half.
- **Stage: typing.** Strongest: the same stage and type with no text field, which is what Eren
  asked for. Weakest: input goes to an invisible `textarea` (`opacity:0; caret-color:
  transparent`) at y=30%, so native selection, cursor moves, paste, autocorrect and keyboard
  dictation all act on text he can't see. The only ways to finish are Enter or tapping the bot,
  and nothing on screen says so.
- **Stage: thinking.** Strongest: short (1.5 s), calm, no spinner. Weakest: all that happens
  is the lyric dropping to 32% opacity. Grayed-out words read as "rejected", and the base
  theme's thinking pulse (pool alpha 0.07 ± 10%) can't be seen.
- **Stage: question.** Strongest: the same menu and the same rules, and he can answer by voice.
  Weakest: the brief asks for "big, bold options" on a blurred background. It gets the same
  15px menu as a pop. The lyric is removed (`is-gone`), so the context ("saç kestirmem lazım")
  disappears just when the question refers to it.
- **Stage: heard.** Strongest: equal rows with the destination on the right ("Teslimler ·
  Perşembe", "Alışveriş", "Bekleyenler") build trust in one glance. Weakest: it closes on its
  own after 1.9 s + 120 ms per row, and it can't be corrected. The rows aren't tappable and
  there is no "not that" choice. A misheard thing goes into the 14-second tour anyway.
- **Stage: placing.** Strongest: the bot as the AI's cursor flies to the place, opens the
  stack itself, lets the thing land and gathers again. This is the brief's central idea, and
  it works. Weakest: 14.3 s for five things; the home scroll jumps several times; the thing
  going into a gathered stack shrinks to 55% and slides right of the title (s-10 mid-frame looks
  like a rendering glitch); the bot parks over row metas and chevrons (s-09, s-24 over "Pazar
  geçti"); every tap during the tour only "rushes" it; and the end state hides every placed
  thing (section 1).
- **Past pop.** Strongest: it never grows the home; a week at a time of day stacks, with a
  "Geçen hafta" step. Weakest: the entry is a 13px, 47%-alpha line at the very end of a
  2-screen page, right where the bottom fade and the bot are. He never finds it.
- **Floating bot.** Strongest: a simple light with two eyes. Bob, blink, nod and settle keep it
  alive without noise. Weakest: tapping it has five meanings (open the stage; close it while
  listening or waiting; finish while typing; answer the question by voice; rush the tour). On
  the waiting screen, the gesture that opened talk now closes it (see evening 1). It also sits
  over the right end of the row at the fold, which breaks "never covers what you are looking
  at".
- **Prototype aid "prova · konuşmuş gibi yap"** sits inside the phone, bottom left, as a dashed
  pill. EYE and ROUND3 both say test controls sit outside the phone. He reads it as part of the
  design.

---

## 3. Motion and timing

**Abrupt**
- When the overview count changes, the text is replaced and flashes from .15 to 1. There is no
  visible cause and the number doesn't roll.
- `.o-stage-ask:not(.is-on){display:none}`: the question block cuts in, and only its words
  animate.
- The floating line disappears on a 2.8 s timer, with no cause.
- `render()` rebuilds the whole flow with `innerHTML` on every change. Hover and focus are lost,
  and any running theme animation on a row is cut (FLIP covers position, not internal state).

**Slow**
- Pop to actionable menu: 1.38–1.83 s, every time, for every thing. The brief says "never
  makes you wait".
- Placing: about 2.9 s per thing (14.3 s for five). Heard → placing: 3.6 s.
- Bot words: 42 ms per word, even for "Buradayım. Söyle ya da yaz." repeated every time.

**Can't be interrupted (intent is dropped, not queued)**
- Tapping a row while another pop is closing: ignored (`openPop` returns while
  `S.scene !== 'home'`).
- Tapping anything during placing: only `rush()`. He can't open a thing, scroll to look, or
  stop the tour.
- Heard: no cancel or correct. A choice made in a menu locks it (`MENU.busy`) until `perform`
  ends, including its pop close.

**Moves without cause**
- The tall pop auto-scrolls under the finger (`openPop`, the `need > 0` path) and takes the
  title and ✕ off the screen.
- Home scroll jumps during placing (`scrollComfort`), several times per thing.
- The background pool drifts with the pointer (desktop only; meaningless on a phone).

**Should move and doesn't**
- Scrolling the history doesn't push the bot down (Eren, dictation 10).
- The background doesn't visibly answer listening, thinking or settling. The settle ring is
  9% alpha, 1.5px. EYE: "the home background moves and means something."
- The bot doesn't react when he closes something on the home (no nod, no glance).
- The overview number doesn't move when a thing closes or lands.
- A thing landing in a gathered stack isn't seen arriving at its real size. It shrinks to 55%
  instead of entering the plate.

---

## 4. Experience holes: five evenings

The person is a student, tired, who never reads 13px gray text.

**Evening 1. Unloading after class (22:40).** He taps the bot and sees "dinliyorum". He takes
three seconds to start. At 2.0 s the stage changes on its own: history slides in, and
"Buradayım. Söyle ya da yaz." appears. He starts talking, but nothing is listening. The line
said "Söyle", so he waits. Then he taps the bot, which is how he started, and the stage closes.
Hesitations: what did I do wrong; did it hear anything; how do I talk now. The mic control is a
40px gray circle in the bottom right that he hasn't noticed.

**Evening 2. Checking what he said yesterday.** He opens the stage, waits and gets history. He
tries to scroll up to yesterday and nothing moves (the lyric layer takes the touch). He tries
again higher up and finds the 24px strip by accident. He taps "Duş" in the history and nothing
happens. Hesitations: is it frozen; is the list only this long.

**Evening 3. Did 2 of 3 hours on Dönem projesi.** He taps the share's ring because "that's
how you close". The share settles to done, the band moves, and today's 3 hours are all logged.
He meant two. He opens the done row and waits 1.4 s. The menu offers "Hepsi bitti / Biraz daha
yaptım… / Geri aç". "Less" is missing, so he picks "Geri aç". He opens it again, waits 1.4 s,
then goes "Daha az yaptım…" → "2 saat" and gets "Bugünü kapattım. Kalan 1 saati pazara
koydum." Three pops, about 8 s, and he reads "pazara" as "pazartesiye". In the pop he also sees
a step "Literatür özeti" with its own ring and isn't sure which ring is the real one.

**Evening 4. The passed deadline.** "Burs formu · Pazar geçti" has been third in today since
Sunday, and to him it reads as a quiet reproach. He opens it and sees "Bitti / Yeni tarih /
Tarihsiz kalsın / Bırak". He wants "not now" and nearly taps "Bırak". Instead he taps "ya da
söyle", says "pazartesiye bırakalım" and gets "Pazartesiye koydum, bugünde sessizce duruyor."
Did it move? He looks and it is still in today, as a quiet row. He concludes it didn't work.

**Evening 5. A packed Saturday, dumping five things.** He speaks for 12 s, answers one
question, then watches the bot tour the home for 14 s while his tap only speeds it up. At the
end the home is back at the top, and none of the five things is visible. There's only a line
over the Ev row that he can't read against the row text. He scrolls to check that "Annemi ara"
is there, and finds it in the bottom fade. Later he wants last week's list. "Dün dört şey
kapandı" is at the very end of two screens, in the faded zone next to the bot, and he never
finds it. He also notices that "sekiz şey" doesn't match the rows he sees.

Hesitations across the five evenings, without repeats: stage stops listening silently; "Söyle"
while not listening; the bot closes the stage; history won't scroll; the history ring does
nothing; the ring on a share closes everything; no "less" on a closed share; two rings for one
piece of work; "Paz"/"Pzt"; "Bırak" read as "not now"; "moved but still today"; the tour can't
be stopped; placed things are invisible; the float line can't be read; the past entry can't
be found; the count doesn't match; a quiet open row looks done; the stack's end is unclear; the
pop's ✕ scrolls away.

---

## 5. Technique (what will block the next passes)

1. **One 1704-line closure.** `OLI.mount` holds the fake data, the model, the copy (Turkish
   strings inside logic), the toy NLU (`understand` hard-codes ids such as `sac`, `bis`,
   `close`), rendering, stage, placing and the event handling. Track D (motion, sound, bot,
   background systems) has no seam to attach to except the motion hooks.
2. **Render by `innerHTML` plus FLIP of every `[data-k]`.** Every mark rebuilds the flow and
   reads two rects per keyed element. That is fine for 30 rows. But it kills element identity:
   theme state on rows, sound hooks per element, focus and in-flight animations are lost on
   every change. A keyed patch (reuse elements by `data-k`) is a precondition for richer row
   motion.
3. **No state machine.** Scenes and phases are strings changed in about 20 places, with a
   generation counter `S.gen` bumped in many of them, `setTimeout` chains, `W()` that collapses
   to 0 under `S.rush`, and `MENU.busy` flags. Intent arriving during a transition is dropped,
   not queued. Interruptibility, the main EYE motion rule, can't be guaranteed at this level.
4. **Stage layout by absolute fractions.** `Y()` = .3h and .6h, `pxTok` offsets, and overlapping
   absolute layers with no per-phase `pointer-events` (the root of the scroll bug). Any new
   stage element has to be placed by hand against magic numbers.
5. **Copy transformed by regex** (`yerleştiriyorum → yerleştirdim`, and so on) in two places.
   Every new sentence breaks past-tense rendering.
6. **The invisible textarea as the type source.** This needs a real `contenteditable` lyric line
   or a visible native field styled as the lyric, before keyboard work goes further.
7. **Performance budget.** The canvas redraws a full-screen linear gradient, a radial gradient
   and a grain pattern every frame at dpr 2 (about 1.2 M px × 3 fills per frame) for a pool you
   can't see. A full-screen `backdrop-filter: blur(16px)` scrim then sits over a canvas that
   animates live, and `.o-home` has a `mask-image` on a scrolling container. On iOS that is
   three expensive layers before any real material exists. Track B's budget should start from
   this.
8. **The time is a constant** (`NOW` = 14:20). Nothing adapts to evening, passed fixed entries
   or the time of day, though time is the background's best source of meaning (brief §6).

---

## 6. The twelve changes, ranked

1. **BLOCKING: make the history scroll everywhere and push the bot.** Give `.o-lyric`
   `pointer-events:none` outside `listen/speak/type`, or hide it in `wait`. Let `.o-stage-past`
   fill from y=54 to the top of the controls, with the "Buradayım" line and the bot inside its
   scroll flow as its last item, so scrolling up carries the bot down with it (dictation 10).
2. **BLOCKING: the menu comes with the card.** Show the menu at about 45% of the pop motion,
   not after the bot's words. The bot's line arrives beside it in parallel. Target: tap →
   first actionable part ≤ 450 ms. Never auto-scroll the pop when it opens. If the menu
   doesn't fit, lay out the card short (collapse explain rows) instead of scrolling the title
   away.
3. **BLOCKING: the end of placing shows what was placed.** The tour visits each thing for at
   most about 0.8 s. Stacks it opened stay open until the end. The home ends at the position of
   the last placed thing, not the top, and every placed thing keeps a soft tag-colored glow for
   about 4 s. Cap the whole tour at about 5 s; beyond five things, place the rest in one sweep.
   A tap during the tour finishes it at once and the tap then goes where he tapped (queue the
   intent).
4. **BLOCKING: waiting must not lie or betray the gesture.** Keep listening for the whole
   waiting phase (the mic stays live, and its control shows that), so "Söyle ya da yaz" is
   true. Change the line to "Dinliyorum. İstersen yaz." Closing the stage becomes a downward
   pull or a tap on the empty area, not a tap on the bot. On the stage the bot only means
   "I'm done talking".
5. **BLOCKING: quiet open ≠ done.** Every open thing keeps a plate (quiet = a fainter plate,
   with title weight unchanged). Only closed forms lose the plate. Done keeps the filled tag
   dot at full color with the title at fg-3. Dropped gets a dash with the title at fg-3,
   struck through once with a 1px fg-4 line (not 27% alpha).
6. **BLOCKING: the float line readable.** Put the bot's home line on a small `surface-2` pill
   (radius r-menu, depth-3) above the bot, never over rows. Remove the contradiction: "Pazartesi
   teslim. Üç gün kala bugüne koyarım." instead of "Pazartesiye koydum, bugünde sessizce
   duruyor."
7. **BLOCKING: test aids outside the phone.** Move "prova · …" into the shell toolbar
   (`.sh-ctl`), with the label changing per phase.
8. **BLOCKING: highlight closes per line with rounded ends** (EYE). Draw `.o-block` as an SVG
   or a per-line-box pseudo element with rounded caps, and keep `box-decoration-break:clone` for
   the wrap.
9. **BLOCKING: packed home ≤ 1.6 screens, and the shoot check set to 1.6.** Stack the quiet
   undated rows into "Bekleyenler" when today has more than 6 entries. Lower the empty top to
   about 22% when the load is packed.
10. **TASTE: one counter per work.** A spread work shows hours only. Its steps become the names
    of the days' shares ("Pazar: Veri temizliği"), with no separate step rings. A stepped work
    with no hours shows steps only. On a closed share the menu offers "Daha az yaptım…" as well
    as "Biraz daha yaptım…".
11. **TASTE: the pop says each fact once.** Replace the label/value table with two plain
    sentences in body size ("Bugün 3 saat, 17:00'ye kadar boşsun. 20 saatin 6'sı bitti, kalanı
    cumaya sığıyor."). The bot line then says only what it offers ("Bugünkü üç saati
    kapatayım mı?"). Use full day names in the share bar ("Pazar", "Pzt" → "Pazartesi") or day
    initials with a weekday color.
12. **TASTE: "Bırak" → "Vazgeç".** It can't be misread as "not now". It needs Eren's decision
    (SPEC lists "Bırak"), so it goes to `OPEN_FOR_EREN.md`.

Also, below the twelve: make the stack's open state a container (a hairline tag-colored rail
on the left from title to last child); put a "Bugün" label opposite "Önümüzde"; give the empty
top a meaning even in Düz (time-of-day light, a pool that visibly grows while listening);
make the heard rows tappable to correct a destination before the tour.

---

## 7. Three things that are genuinely strong and must not be lost

1. **The bot as the AI's cursor in placing.** It flies to the place, opens the stack itself,
   lets the thing land and gathers the stack again. This is the brief's core idea made real.
   Fix its length and its end state. Don't replace it.
2. **The overview pair "Bugün beş şey sende. / Yedi şey daha bende."** It states the promise
   in two lines: what is on you, and what is safely held. Every future theme should start its
   hierarchy from it.
3. **One choice bubble with flat joins, stepwise with a back header, the same on the pop and
   on the stage.** It is Eren's drawing, exact, and it carries every ending without a single
   button elsewhere. Keep the component, change only when it arrives.
