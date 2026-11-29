# Port dossier: the why behind the numbers

For a native builder who never saw the two days of work. An index: short entries, links. Numbers are in
`design/tokens.json` and `docs/design_spec.md`; the method in `docs/native_parity.md`. Quotes are Eren's own words
(dictated, so speech-to-text slips are left as they are). D = dictation, M = message, archives in `docs/eren/`.
Before any taste decision read `docs/eren/EYE.md`, `docs/exemplars.md`, `docs/quality_gate.md`.

## Cross-cutting

**The product law.** Relief: "Söyle, unut, ben tutuyorum." No guilt, no praise, no red, no streaks, no exclamation
marks, no confetti, no "overdue" (`CLAUDE.md`, EYE "Feeling"). A passed deadline says "geçti" in the quiet tone.

**Rules a port must keep**
- Feeling first, then utility, then technique; write the feeling before building a screen (`CLAUDE.md`).
- The quality gate, 11 lines (`docs/quality_gate.md`): reason for every mark, ≤ 3 alignment lines, one spacing scale,
  two type sizes on rows, palette only, each fact once, smallest form, the same element moves, real size.
- State → style, nothing per case: one style function per state and area (`design_spec.md` §3); the owner: colour,
  corner, motion and reaction bound to one system, so any state just works.
- "What arrives on a spring leaves on the same spring" (EYE, M27). Everything interruptible; nothing jumps.
- Few things, each finished: "Few things, each excellent. Many props with none beautiful = unusable" (EYE, D22).
- When he corrects a detail, change that detail only (EYE, M29).
- On feel and performance: "genel olarak botun hareketleri sırasında da bazen takıldığı olabiliyor" (D13);
  "onu törpülemek zaten hani en iyi animasyon akıcılığını vesaire sağlamak zaten bir iş" (D20). He expects native
  smoothness; a hitch is a defect, not a detail (parity §3 budgets).
- He did not know a port was needed; he assumed the prototype "just runs" on the phone. Explain the port in plain
  words when you show progress (`native_parity.md` §1).

**Headings a port needs that are easy to forget** (each needs an owner and a check before the first TestFlight)
| Heading | What to decide or build |
|---|---|
| Launch and first frame | the light and the header in the very first frame, no flash, no layout jump |
| Cold start with data | snapshot loaded before first frame; a placing in flight resumes from the queue |
| Keyboard and safe areas | lyric line never under the keyboard; header share of the safe height |
| Interruptions | a call, Siri or backgrounding mid-dictation keeps the words (the queue); audio session restored |
| Permissions denied | mic or speech denied: typing path stays whole; one calm line, never a nag |
| Low Power Mode, thermal | light to Q0/Q1; springs untouched |
| Offline | placing queued, one calm line; nothing lost (`ios/README.md`) |
| Long text, long lists | titles one line with ellipsis on rows, full in the pop; a full day near 1.5–2 screens by stacking |
| Empty states | no deadlines line exists; a truly empty day was never designed (ask him, with a sample) |
| Time zone, midnight roll | "today" rolls at midnight while open; shares and day line recompute without a jump |
| Localisation growth | tr dev language, en second; +30 % length without clipping (`design/copy_tr.json`) |
| Haptics and sound map | contact moments only, never while the mic listens (`design_spec.md` §8) |
| App icon and name | placeholder today; a real icon is a taste decision for him |
| Data migration | snapshot is versioned JSON (`OffloadCore`); add a migration test per version |
| Diagnostics on device | crash logs via MetricKit; no third-party SDKs; privacy manifest stays true |
| Tuning the assistant | on-device trace log (transcript hash, route, ops, rejections, undo within a window, latency, tokens), §49 |

**How to ask the owner.** Show, do not tell: a small sample on the phone (or the Referans screen side by side),
never a paragraph. One question at a time, with why you ask, guiding and specific ("how does the pop's opening feel
at this speed"), not "what do you think". A taste choice reaches the app only after he saw a sample (gate 11).
Variants are directions of one version; sort them into visible tiers, hide nothing. Turkish to him.

## Per surface

### Header and day sentence
- Feeling: calm overview; the top of the room is for the light, not for text.
- Loved: the plain sentence "Bugün beş şey sende." with one sub line (SPEC; exemplars).
- Rejected: header too high or too low, "position chosen without him" (M24, D13): "en üstteki selamlama yazısı yine
  çok yukarı kaymış" (M24). The header never moves with the load (EYE).
- Do not copy: nothing known. Data: `components.home.header.*`, golden `home.light`, `home.full`.
- Open: the header's height (35 % is the current pick; 29 / 35 / 41 were offered), the sentences' copy.

### Day line ("the shape of the day")
- Feeling: the day's fixed entries at a glance, opening into the day without a new screen.
- Loved: "Tıkladığında çok güzel, beautiful bir animasyonla dikey forma gelir ve detaylanır" (D17).
- Rejected: bead and string: "günün çizgisinde boncuktan sarkma ve kurdele ikisini de beğenmedim" (D22); "rastgele
  bir yapay zeka … çizgi ekle desem böyle bir şey yapar" (D22). Chevrons (D13, D17). Vertical day strips (D18).
- Do not copy: the ~100 ms mid-swing where texts pass close (core_pass6a weakest).
- Data: `motion/dayline.open|close.json`, spec §5.2.

### Deadline strip and day bar ("Sıra")
- Feeling: deadlines noticed as deadlines without red; nothing feels missed because the next card peeks.
- Loved: "Vallahi sıraya bayıldım ya" (D18); several seen at once, slides block by block (exemplars).
- Rejected: Deste, Takvim şeridi, Pencere; week samples A and B (§37, §42).
- Do not copy: the window reading when two visible cards share a day (core_pass9 weakest: needs his eye).
- Data: `strip.*` goldens, `motion/strip.slide.json`, spec §5.3. Open: the day-bar window's meaning.

### Rows and marks (Rafine Yıldız)
- Feeling: small clay pieces you can hold; the shape says the area with no learning.
- Loved: refined marks, "a refinement I would not notice but like" (D17); area name beside the mark (D17); tick bead
  for a closed share (D17).
- Rejected: hollow outline marks beside filled ones "look odd and oversized" (M27); "Bugünkü payı kapandı da yani
  oymatik ucuz duruyor" (D17, the carved form); "Halkadan nefret ettim" (D15, the ring); logos that "güzel gözükmüyor"
  on Staj maili and Pasaport (D22). Done and dropped may never be confused (EYE).
- Do not copy: plate tint missing on the share inside a work (spec §10 #2).
- Data: `marks` (path data), `row.*` goldens, spec §5.4.

### Calendar leaf
- Feeling: "date" said with no learning.
- Loved: "Gerçekten takvim yaprağına bayıldım" (D15).
- Rule: only on things with a deadline. Open: the leaf's day is a third type size (§41 noted it).
- Data: `leaf`, spec §5.5.

### Groups (the stack)
- Feeling: one thing that tells its size; variety inside stays visible.
- Loved: "C'de bu evi klasörleme şekline bayıldım" (D14); squares then rows by density (D18).
- Rejected: left rail (D13); back layers brighter than the front ("feels like a bug", D13); sliding squares (D18).
- Do not copy: pieces crossing with overlapping text on rapid reversal (QA2 #4); the uncaught tick error at 9+ (QA2 #1,
  fixed in pass 7: keep the rule that a waiting staggered motion is never resolved early).
- Data: `group.*` goldens at 2, 4, 9; `motion/group.open|close.json`; spec §5.6.

### Work with shares
- Feeling: a big work held as today's small share; the whole stays behind, small.
- Loved: "short and minimal was its beauty" (D16, D22): "önceki halinin güzelliği çok kısa ve minimal olması" (D22).
- Rejected: the step-task card, "pretty, says nothing" (D18); a big open form (D22).
- Do not copy: rows below lagging the growing card, text drawn over each other for 45–165 ms (QA2 #2).
- Data: `work.*` goldens, `motion/work.open|close.json`, spec §5.7.

### Pops (design A)
- Feeling: what you touched comes to you and goes back to where it is now; the bot speaks once, then the choices.
- Loved: design A, "Bot söyler: bir cümle, sonra seçenekler" (§41); open from its place with a blur behind, no
  drawers or sheets (EYE). "Ana ekranın üzerinde blurlayarak öne çıksın istiyorum" (D13).
- Rejected: pops built without a concept: "pop-up'lar ince çalışılmamış özellike yatay dikey çizgiler doluluk boşluk
  tipografi, renk…" (M24); close buttons (pass 9 removed ✕).
- Do not copy (QA3_pops A–H, fixed in pass 10, keep the fixes): head not the touched element; colour mismatch; home
  unblurring before the card is home; head text cut by the clip; landing off the row's new form. Still in the browser:
  **late blur on first open** and **the bot ending behind the choices** (he sees it on "Sonuç bölümünü yaz"): both are
  native requirements (spec §5.8, §5.11; parity §3). Also the scrim's CSS-transition lag (spec §10 #1).
- Data: `pop.*`, `menu.*` goldens; `motion/pop.open|close.json` (p, plate, scrim per frame); spec §5.8.
- Open: whether a short thing's barely-growing card reads as "opening" (core_pass8 weakest).

### Stage and highlight
- Feeling: talking never leaves home; the home stays, blurred, and the words come forward.
- Loved: keyboard + mic pair (D13); highlight A "Aydınlık zemin", text comes forward (D22).
- Rejected: underlines: "D'yi beğenmedim çünkü çizgi yazıyı çok kesiyor" (D17), "alt çizgiyi beğenmedim" (D17);
  the iPhone keyboard's dictation as the way to talk (§42); a separate page for the stage (D13).
- Do not copy: stage cut on reversal (QA3_bot_stage A, fixed: `scene` spring); frame hitches at open (QA3 E).
- Data: `stage.*` goldens, `motion/stage.open|close.json`, spec §5.10. Open: mic live while waiting (OFE 13).

### Background light and surface
- Feeling: soft natural light as on a sea floor under a slight swell, darkening downward; alive, never lines.
- Loved: "Dip ışığı" (D17), "hafif kabarmasının arttırılmış hali" (D17); "kilin morunu daha çok sevdim" (D13).
- Rejected: "Işıkta beliren blur o kadar iyi gözüktüğünü düşünmüyorum" (D22: the light-revealed clay); edge glow:
  "Kenar ışığı da benim zaten nefret ettiğim bir tasarım" (D15); any traceable line; more plum (D22).
- Wanted, not built: "konuşmaya sese tepki veren bir ışık" (D5; light that answers the voice; the listen uniform exists).
- Do not copy: tile scale changing with quality (spec §10 #8).
- Data: `background`, `assets/*.glsl`, `assets/surface_tile_512*.png`, spec §6. Open: warmth, grain ("Gren"), floor.

### Bot
- Feeling: a little otherworldly companion; sweet because it is not human.
- Loved: the plain clay ball (D13, D22): "Botta bence ana karakter anlamamız güzel" (D22).
- Rejected: "bu kadar insansı olması bence onu biraz bozmuş" (D22); hands, wardrobe, variants; a held squint (M27, M29).
  Never parked in a corner; floats, travels, talks little (EYE).
- Do not copy: bot squeezed behind the speech box (QA3_bot_stage B), moods overwritten after travel (C), crossing
  stage text (G). Parked (§43): port as is, no new design.
- Data: `bot`, spec §5.11.

### Sounds and haptics
- Feeling: a reward is weight, never praise; five material sounds at contact moments only.
- Rule: never while the mic listens; late night quieter (spec §8). He found big keyboard-and-voice buttons tiring
  ("büyük klavye ve ses tuşlarıyla uğraşmak", D1); controls stay small.
- Data: `assets/sound_*.wav`, `haptics`. Open: the timbres were never shown to him on a phone.

## Open taste questions (ask one at a time, with a sample)
Bot (parked) · header height and the header sentences · the day-bar window's meaning · Gren on the blurred
surfaces · light warmth · the empty day · the leaf's third size · mic live while waiting (OFE 13) · "Bırak" or
"Vazgeç" (OFE 16) · the app icon. Pending list: `docs/OPEN_FOR_EREN.md`.

## Where the evidence lives
`sketches/iskelet/reports/core_pass1..10a.md` (each "Weakest part"), `QA.md`, `QA2.md`, `QA3_pops.md`,
`QA3_bot_stage.md`, `critique_core.md`; `docs/eren/LEDGER.md` (every request traced), `POOL.md` (merged wants),
`docs/decision_log.md` §31–§49, `docs/JOURNEY.md`.

## Lead rulings on the prototype's own inconsistencies (2026-11-29)
Native follows these, not the prototype:
1. Scrim: tied to the pop's progress exactly (the prototype's lag is a leftover CSS transition).
2. A share inside a work keeps its area tint (the prototype loses it through a CSS conflict).
3. Font weights: three (regular, medium/semibold for titles, bold for the header). Map the six found to these; list any that does not fit for the lead.
4. Type sizes: rows keep two (16 / 13.5). Elsewhere on the home use the token scale only; where the prototype has an off-scale size, take the nearest token and note it. The calendar leaf's tiny day label is the one accepted exception.
5. `popClose` is legacy: one pop spring both ways.
6. Surface grain scale is constant; quality levels change only the light pass.
7. A stack of one thing is shown as a row, not a stack. No invented menu items: menus come from the operations the core allows for that thing's state.
8. Empty day: has its own state in the Gallery (header line "Bugün açık." until Eren decides the header voice).

## Lead rulings on model gaps found by the fixtures (2026-11-29)
The prototype's fake day needed things the core did not model. Rulings (core changes are the cloud side's job; native reads fixtures as they are):
1. An undated thing the user keeps in today: the core gains `pickedFor: Day?` (a thing can be chosen for a day without a deadline). To do in OffloadCore.
2. A thing whose deadline has passed is shown in today, as a fact ("geçti"), never as overdue or red.
3. Deadline words ("5 gün", "23:59", "geçti") are derived from the date by code, never stored.
4. Earlier effort on a work = closed shares on past days.
5. A steps-only work without a deadline has no "today's share" unless picked for today (ruling 1).
6. Areas: fixed entries carry no area colour of their own (neutral); past-day rows use the thing's own area. The prototype's extra tints (sage, peach) are not areas.
7. The bot's lines in fixtures are display samples only; real lines come from the assistant.
