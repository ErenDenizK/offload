# GAPS: what he asked for that is not finished (through dictation 19; built-marks refreshed after core pass 5, 11-29)

Date: 2026-11-29. Audit of `POOL.md` against the repo. Question (D19-05): "did anything I asked slip,
especially about the bot: were those words wasted, or is someone working on them?"

## Short answer

- Bot words were NOT wasted and none are Lost. Every bot wish from dictations 2, 3, 13 and 19 has a ledger row and a pool line.
- Built: the rig, five designs, moods by posture, five sounds, haptics, owner colour/design switch (test control only).
- Not started until today: body animations, funny reactions, activities (laptop, coffee), a real customization screen.
  Asked in D13-40 (morning); `sketches/bot/` was only created on 11-29 after D19. The gap was about half a day.
- Weak spots: no phone-size proof of moods; no owner-facing customization; "glad" and other reactions do not exist yet.
- Nothing from his review rounds slipped, but many decided items live only in studies, not in the skeleton (core pass 5 runs now).

## Totals (refreshed 11-29 after core pass 5)

123 wishes in the tables below: 50 Built, 29 In a study, 44 Recorded but not started, 0 Lost.
(Audit as first written: 30 Built, 49 In a study, 44 not started. Core pass 5 moved 20 wishes from "In a study" to "Built".
The 116 / 26 / 46 / 44 in PLAN.md was a count made before the last rows were added.)
Now built since this audit: gap 3 (animation language) and gap 4 (decided parts in the skeleton) are mostly closed by core pass 5.
Still open from the ten: 1, 2 (bot study running), 5 (review hub), 6, 7 (pass 6 part A running), 8, 9, 10.

## How statuses are read (strict)

- **Built**: a file in `sketches/iskelet/` or a report proves it. If I could not find the proof, it is not Built.
- **In a study**: a folder under `sketches/` holds it, or core pass 5 is meant to build it (running, no report yet, so not Built).
- **Recorded but not started**: in the ledger, decision log or pool; no file, no running job.
- **Lost**: said in an archive, in no ledger row and no pool line. Count: 0 (see the end).

Paths: IS = `sketches/iskelet/`, R = `sketches/iskelet/reports/`.

## The ten biggest gaps

1. **Bot activities and body animations** (laptop, coffee, glad, funny). D13-40. Recorded for 12+ hours, study just started in `sketches/bot/`.
2. **Bot customization the owner can reach.** D13-19, OFE 17. Only a test control outside the phone exists (R/core_pass2.md). No settings page, no answer on how much.
3. **One animation language across all open/close and form changes.** D18-03, D18-11, D19-04. Only the group spring is unified (R/core_pass4.md); the rest is in core pass 5 (running).
4. **Decided parts still outside the skeleton:** leaf + Sıra deadlines, Rafine marks, tick bead, groups by rules 1+4, works week graph, light, surface. All are in studies only until CP5 reports.
5. **Review hub page** `sketches/review/` (D19-03). The folder does not exist. He will return to many separate links.
6. **Highlight of caught words.** D17-05..08. Three variants wait for his one answer (DL §38); the skeleton still has the old one.
7. **Day line collapsed/expanded morph.** D17-10, D17-11. In `sketches/material3/` only.
8. **Bot moods are hard to read at real size** (R/core_pass2.md, "weaknesses"; R/core_pass3.md "close in a still frame at 33 px"). Posture fix helped; not proven on a phone.
9. **Bot stutter on a real device.** D13-39. Jumps fixed (R/core_pass4.md item 9) but dropped frames are unmeasured on hardware.
10. **Repeating / hourly things in V1.** D16-25, OFE 4, OFE 18. Waiting for his answer; no model exists.

---

## 1. Product purpose and principles

| Wish | Status | Evidence or next step |
|---|---|---|
| UI for any load, minimal, least tiring (D14-13) | In a study | CP5 builds one skin; no report yet |
| Nothing feels heavy (M9-01) | In a study | CP5; checked by `shoot.js` "packed home < 2 screens" (R/core_pass4.md) |
| Big picture and small feeling-carrying details (M3-16) | Recorded but not started | Ledger row says LOST; POOL topic 1 line; no owner |
| Public app later (D6-09) | Recorded but not started | `docs/idea_pool.md`, parked on purpose |
| Special sauce: UI + bot, both excellent (D14-15) | In a study | UI: CP5. Bot: `sketches/bot/` |
| Every dictated word ends in a kept item (D14-17, M12-01) | Recorded but not started | Rule in CLAUDE.md; product logic not built (no iOS code) |

## 2. Working method and reviews

| Wish | Status | Evidence or next step |
|---|---|---|
| Nothing hidden, tiers "look here / similar / probably not" (D19-01, D19-02) | Built | `docs/work_system.md` "Review load" rule 1 (corrected) |
| One tidy page to review everything together (D19-03) | Recorded but not started | STATE.md: build `sketches/review/index.html` after CP5 and bot study; folder absent |
| Trail of stages for a later talk (D18-21) | Built | `docs/JOURNEY.md` |
| Use the logs to improve the workflow (D18-22) | Built | `docs/work_system.md` "Review load" |
| Judgment info on the face of each study option (D16-29) | In a study | `sketches/material3/index.html` has "Neye bak / Ne zaman" fields; older studies do not |
| Drop or keep the Turkish notes view (D16-29 vs M3-17) | Recorded but not started | CLAUDE.md still demands it; question 8 in POOL |
| Log every version in the test screen (M5-12) | Built | `sketches/workbench/log` |
| Prototype variants of one version, not separate prototypes (D13-32) | Built | `sketches/light/`, `light2/`, `material3/` are variants of one thing |

## 3. Home page structure

| Wish | Status | Evidence or next step |
|---|---|---|
| Header never moves with load (D13-31) | Built | R/core_pass4.md item 1: header y 266.2 equal on light and full |
| Scroll not endless or anxious; predictable (D13-35, D14-02) | In a study | Packed home 1.67 screens (R/core_pass4.md); his feel check pending; Sıra peeks in CP5 |
| Opening the bot never leaves the home; blurred veil (D13-37) | Built | R/core_pass4.md "stage over the blurred home" (blur 9.6 px); one question left on balance |
| Deadlines seen early (D14-03) | Built | R/core_pass5.md Stage 4: Sıra strip under the day line, above "Bugün"; his feel check pending |
| Dense home vs not tight (D1-06 vs D13-35) | Recorded but not started | POOL topic 3 conflict; "density test" not run |
| Navbar need (M5-08) | Recorded but not started | Open since round 3; waits for a real use |
| Equal widths of understood items (M4-13) | Recorded but not started | No trace of a build in reports |

## 4. Opened thing, touch and choice menu

| Wish | Status | Evidence or next step |
|---|---|---|
| Menu of an opened thing more readable in every skin (D13-18) | Built | R/core_pass4.md item 6 (one bubble, up to 320 px) |
| One gesture, one meaning; tap opens (M5-03) | Built | `sketches/iskelet/SPEC.md` "Touch grammar" (he never confirmed) |
| Choice buttons full width or small (D3-30, OFE 7) | Recorded but not started | Waiting for him |
| Hold vs tap to talk about a thing (D1-22, D1-28, OFE 8) | Recorded but not started | No prototype; SPEC says tap |
| More can be done with pop-ups (D18-19) | In a study | CP5 deadline overview pop; nothing wider planned |
| "One fact once" and Bırak/Vazgeç (OFE 15, 16) | Recorded but not started | Lead's taste items; not shown to him |

## 5. Groups

| Wish | Status | Evidence or next step |
|---|---|---|
| Group opens and closes as one smooth whole; no rail (D13-26, D13-27) | Built | R/core_pass4.md item 5: rail gone, one spring for body, children, chevron |
| Back layers read as behind (D13-09) | Built | R/core_pass4.md item 4: stacking-context fix |
| Squares when name fits, rows when not; steps with count (D18-02) | Built | R/core_pass5.md Stage 2 and "Verified" (8 to 9 things: same DOM elements, largest per-frame change 14 px) |
| Every form change is a morph (D18-03) | Built | R/core_pass5.md Stage 2, 3, 5 (keyed patching, FLIP, size morph; interrupt 12/12). Not built: overview cards do not travel back individually |
| Pile of three, hierarchy, none too small (D17-15) | Built | R/core_pass5.md Stage 2 "Closed group": pile "Dengeli üçlü", no chevron, no preview |
| Gathering needs its own animation (D2-06) | Built | R/core_pass4.md item 5 (one spring, reversals keep velocity) |
| Box with header, no breaking lines (D14-09, D16-21) | In a study | work_group2; CP5 |

## 6. Works with shares

| Wish | Status | Evidence or next step |
|---|---|---|
| Share in front, whole behind, tap grows the week graph (D4-09, D16-22, DL §37) | Built | R/core_pass5.md Stage 3 (morph 330x77 to 350x147 over about 300 ms) |
| Size shown, not hours as numbers only (D18-05) | Built | R/core_pass5.md Stage 3: segment per day as long as its hours; columns with real heights |
| States in different colours (D18-09) | Built | R/core_pass5.md Stage 3: done, today, remaining in different colours |
| Numbers on one common baseline (D18-07) | Built | R/core_pass5.md Stage 3: day and number together under the columns (lead's choice) |
| Closed and open forms agree (D18-06) | In a study | CP5 |
| Assessment of the cards with pros and cons (D18-04) | Recorded but not started | Ledger says given in chat; no file holds it. Write it into the review hub |
| Step task form (D18-08, OFE 18) | Recorded but not started | Decided as "not built"; question open |
| Does the spread-work model feel right (OFE 5) | Recorded but not started | Needs his hand on the skeleton |
| One counter per work (OFE 14) | Recorded but not started | Lead's critic item |

## 7. Completion, steps and the past

| Wish | Status | Evidence or next step |
|---|---|---|
| Steps and subtasks feel better (D1-29, D2-21, D13-04) | In a study | CP5 work form; `docs/spread_work_model.md` |
| Past not growing downward; smarter past (D1-24, D2-08) | Recorded but not started | `docs/research/past/proposal.md`, never tried |
| Home last line wording (OFE 3) | Recorded but not started | Waiting for him |
| Done vs give up never confused (M6-05) | Recorded but not started | Spread-work model text only |

## 8. Deadlines

| Wish | Status | Evidence or next step |
|---|---|---|
| Deadline noticeable, no red (D13-38) | Built | R/core_pass5.md Stage 1 "Calendar leaf" on every dated thing; "geçti" without red |
| Sıra strip, next card peeks (D18-16) | Built | R/core_pass5.md Stage 4: 2.5 cards visible, snap, peeking card sits back |
| Tap: blur, overview in a calendar list (D18-15) | Built | R/core_pass5.md Stage 4 "Overview": over the blurred home, grows from and returns into the strip |
| Better scroll feel and spice (D18-14, D18-16) | In a study | CP5 |
| Mercek as widget candidate (D18-13) | Recorded but not started | DL §37; widgets are later |
| His own horizontal strip idea (D16-14) | In a study | deadlines2; unclear whether Sıra absorbs it |
| Yaklaşan may feed last-minute habit (D16-04) | Recorded but not started | A question, never decided |

## 9. Day line

| Wish | Status | Evidence or next step |
|---|---|---|
| Collapsed sentence line A or B; text lead's call (D17-10) | In a study | `sketches/material3/index.html`; DL §38 text rule |
| No chevron; tap becomes a vertical schedule with a beautiful motion (D17-11) | In a study | material3 day line morph |
| Kil's day line reads as a line (D13-21) | In a study | CP5 |
| Where the day line lives (D1-04) | Recorded but not started | DAY_SHAPE proposal only |
| Routines, "when I am busy", chosen things (D6-17..D6-20) | Recorded but not started | Not asked of him yet |
| Calendar side at all (OFE 9) | Recorded but not started | Decides V1 scope |
| Repeating / hourly things (D16-25, OFE 4, OFE 18) | Recorded but not started | Waiting for him |

## 10. Marks and colour code

| Wish | Status | Evidence or next step |
|---|---|---|
| Rafine star family, area name beside (D17-12, D17-13) | Built | R/core_pass5.md Stage 1 "Marks" and "Areas": area name opens the detail line |
| Tick bead for share closed (D17-14) | Built | R/core_pass5.md Stage 1 "Marks": share closed = cream tick bead |
| Everything a clay ball is wrong (D13-23) | Built | R/core_pass5.md Stage 1: refined Yıldız family replaces the clay ball |
| Do not repeat a badge on every thing (D3-04) | Recorded but not started | EYE only |

## 11. Caught-word highlight

| Wish | Status | Evidence or next step |
|---|---|---|
| Text comes forward, bar with a gap, never dominant (D17-05..08) | In a study | `sketches/material3/index.html` highlight; his answer pending (DL §38) |
| One continuous block of meaning (D2-18) | In a study | Ledger cites SPEC and CONTRACT `.mks`; he found it broken (M6-07); no report proves the fix |

## 12. Palette and theme system

| Wish | Status | Evidence or next step |
|---|---|---|
| Erik ve kayısı palette in the skin (D15-03) | Built | R/core_pass5.md Stage 1 "Palette"; shell opens on Kil |
| Theme system with mood slider (D15-04) | In a study | slider tool in `sketches/material2/index.html`; not in skeleton |
| Owner may choose a palette (D13-19) | In a study | Bot colour switch only; no app palette picker |
| Texture feels a bit different from clay (D15-02) | Recorded but not started | "I will say how later" |
| Kil colourless and monotone (D13-29) | In a study | Warm palette in CP5 |

## 13. Typography and balance

| Wish | Status | Evidence or next step |
|---|---|---|
| At most two sizes on rows (D13-24, D13-30) | Built | R/core_pass4.md item 7 (15 px and 13 px; `shoot.js` rule) |
| Chevrons aligned (D13-25) | Built | R/core_pass4.md item 8 (one x at 354 px) |
| Tile text balanced (D16-18) | In a study | work_group2; CP5 |

## 14. Background, light and texture

| Wish | Status | Evidence or next step |
|---|---|---|
| Sea-floor light, no lines (D15-06, D15-07) | Built | R/core_pass3.md background engine; study `sketches/light/index.html` |
| Tuned light: swell 1.12, scale 0.95 (D17-03) | Built | R/core_pass5.md Stage 1 "Background": swell 1.12, speed 1.12, scale 0.95 |
| Surface "Işıkla beliren kil" (DL §38) | Built | R/core_pass5.md Stage 1 "Background": plates carry no texture, grain where light falls |
| Material and colour inside the texture (D17-02, D17-04) | In a study | light2 |
| Light that reacts to speech (D5-03) | Built | R/core_pass3.md uniforms `listen`, `level`; may not survive the new light |
| Shader research for beauty and speed (D15-08) | In a study | Notes beside `sketches/light/` |
| Mist and sand as materials (M12-03) | Recorded but not started | `docs/idea_pool.md`, parked |
| Real fps on a device (Q3) | Recorded but not started | R/core_pass3.md "unmeasured (software GL)" |

## 15. Bot (form, customization, behaviour)

| Wish | Status | Evidence or next step |
|---|---|---|
| Touch it, it comes, listens, nods (K-12) | Built | R/core_pass2.md; SPEC "Talking"; gestures nod, settle, wake in `core.js` MOODS |
| Bot talks a little, not "anladım" (M4-11) | Built | SPEC tour line; marked provisional (R/core_pass2.md) |
| Flies beside the task it edits; scrolls to changes (K-14, M4-09) | Built | R/core_pass1.md "placing tour" 4.56 s |
| Bot opens closed days (M5-15) | Recorded but not started | Ledger cites the workbench CONTRACT only; in IS the tour just leaves stacks open (R/core_pass1.md) |
| Five designs, one chosen, owner switch (T12-05) | Built | `core.js` BOT_DESIGNS (Çakıl, Damla, Fener, Bulut, Kor); `app.setBot`; shell control outside the phone (R/core_pass2.md) |
| Moods by posture (rest, listen, think, speak, wait, attend, sleep) | Built | R/core_pass3.md "Review fix 1"; weak at 33 px |
| Base everything on Kil's bot (D13-07, D13-19, D3-20) | Built | R/core_pass5.md Stage 1 "Bot": rig design `kil`, the skin's default |
| Owner customizes the bot, palette selectable (D13-19) | In a study | `sketches/bot/` (just started); only the test control exists |
| Body animations: thinking, reacting, glad (D13-40) | In a study | `sketches/bot/`; "think" posture exists, "glad" does not |
| Activities: laptop, coffee, funny versions (D13-40) | In a study | `sketches/bot/`; no trace in IS (grep: none in `core.js`) |
| Adapts to every situation (D19-06) | In a study | `sketches/bot/` |
| No stutter, edge-case travel (D13-39) | Built | R/core_pass4.md item 9; device check not done |
| Bot never parks in a corner vs bottom right on home (M5-01 vs DL §27) | Recorded but not started | He never confirmed DL §27 |
| Customization amount (OFE 17) | Recorded but not started | Waiting for him |
| Offline mood trigger | Recorded but not started | R/core_pass2.md: "no trigger exists in the sketch" |

## 16. Stage

| Wish | Status | Evidence or next step |
|---|---|---|
| History rows not too tight (D13-10) | Built | R/core_pass4.md item 3 (6 px between rows, 40 px height) |
| Messages scroll, bot pushed down (D10-01..03) | Built | R/core_pass1.md item 1 (scroll 290 px, bot pushed 72 px) |
| Mic live while the stage waits (OFE 13) | Recorded but not started | Waiting for him |
| Tap bot to talk, hold to type (D1-28) | Recorded but not started | No prototype |

## 17. Motion

| Wish | Status | Evidence or next step |
|---|---|---|
| Continuous, interruptible, every change visible (T12-03, EYE) | Built | R/core_pass1.md "motion runtime" (spring channels; `interrupt.js` suite) |
| One animation language for all forms (D18-11, D18-03) | Built | R/core_pass5.md Stage 5; SPEC "One animation language"; THEME_API §10; interrupt 12/12 |
| Refine open/close later (D13-34) | Recorded but not started | "after forms are chosen" |
| Sıra scroll spice (D18-16) | In a study | CP5 |
| Reduced motion gives a still complete picture | Built | R/core_pass3.md `reduced.js` |

## 18. Sound and haptics

| Wish | Status | Evidence or next step |
|---|---|---|
| Sound effects (T12-04, M3-10) | Built | R/core_pass2.md five sounds, measured peaks; `sound-probe.js` |
| Haptics (DL §7) | Built | R/core_pass2.md `OLI.HAPTICS` map; data and `vibrate` only, no device test |
| What sound he likes | Recorded but not started | He never said; D19-06 says sound is enough for now |

## 19. Widgets and later ideas

| Wish | Status | Evidence or next step |
|---|---|---|
| Widgets: horizon, project progress, counters (D14-11) | Recorded but not started | DL §33 Later; no widget file anywhere |
| Mercek as a widget (D18-13) | Recorded but not started | DL §37 |
| Mood-slider theme system in the app (D15-04) | In a study | material2 tool only |
| Components that open into a list (D18-15) | Built | R/core_pass5.md Stage 4 "Overview" (one case) |
| Bas konuş panel, Kil as own concept, life-area page (D2-17, D3-28, D1-16) | Recorded but not started | `docs/idea_pool.md` |

## 20. Technical side

| Wish | Status | Evidence or next step |
|---|---|---|
| Free speech-to-text first (D7) | Recorded but not started | `docs/research/speech_to_text.md`; no test run |
| Ten real recorded sentences (OFE 10) | Recorded but not started | Only he can record |
| Honest check of what was skipped (D6-13) | In a study | This audit and POOL |
| iOS app | Recorded but not started | `ios/` not created (CLAUDE.md) |

## 21. Budget and agents

| Wish | Status | Evidence or next step |
|---|---|---|
| Lead decides in batches; he looks in about an hour (D19-07) | Built | DL §39; STATE.md |
| Evaluate token losses (D14-19) | Built | `docs/work_system.md` "Budget review 11-29" |

## 22. Repo, commits, PRs

| Wish | Status | Evidence or next step |
|---|---|---|
| `main` branch (OFE 1) | Recorded but not started | Waiting for him |
| Both names on commits (D7) | Recorded but not started | This session's trailer names Claude only (POOL topic 22) |

---

## The bot question in one table

| Ask | Where he said it | Now |
|---|---|---|
| Certain, loved, Grok-like but ours | K-12, K-15, K-16 | Built (five designs) |
| Reacts, nods, listens | K-12, D3-20 | Built |
| Moves with you, no stutter | D2-16, D13-39 | Built; device unproven |
| Body animations, reactions, glad | D13-40 | In a study (`sketches/bot/`) |
| Laptop, coffee, funny | D13-40 | In a study; not in the skeleton |
| Owner customizes | D13-19 | Test control only; study started |
| Adapts to every situation | D19-06 | In a study |
| Sound enough for now | D19-06 | Built, no more work |

## Lost

Nothing found Lost. I searched the dictation files 1 to 19 and `2026-11-28_earlier_messages.md` for bot, ajan, karakter, tepki,
animasyon, ses, haptic, widget, özelleştir, kahve and komik. Every hit maps to a ledger row or a pool line.
The ledger's own LOST rows (M1-04, M3-08, M3-16, D1-09, D1-37, D5-07) are old; none concerns the bot beyond M3-08 and M3-16,
which POOL topics 1 and 16 now carry.
Not covered here: dictations 20 and 21 (archived and in POOL.md; their wishes are in the ledger sections D20 and D21; the bot dressing wish D21-06 belongs to the bot study).
