# Open items inventory, 2026-12-09

Written by the ledger-keeper agent at the lead's request, after T112 (`docs/eren/2026-12-09_dictation_112_finish_the_app_plain_theme.md`). It is the input to the roadmap; it is not the roadmap. Nothing else was edited and git was not used.

## How to read this

States, decided from the records only (a vague mention is not a trace):
- **OPEN**: asked or planned (or decided on paper), not done.
- **BUILT-UNSEEN**: in code (or on the phone), he has not judged it. Rows marked "on the phone since <commit>" in `ios/reports/motion_coverage.md` count here.
- **WAITS-FOR-HIM**: a verdict, answer, money or account only he can give. The last column says what the lead could decide instead.
- **CUT**: explicitly cut or given up, with the place.
- **DONE**: built and either judged by him or closed by a test or report.

Owner: lead = docs, sketches, `ios/OffloadCore`, `ios/OffloadKit`. Mac = the Mac session, which owns `ios/Offload` (app), scripts and installs. Per `docs/SESSION_MESSAGES.md` (last rows), the Mac session's record shows it disconnected since 2026-12-07; the lead asked on 12-09 whether it is reachable and no answer is recorded. Every "Mac" row depends on that.

Newest word wins. Applied here: T112 (12-09) and DL section 73 (12-09) override ROUTE, SCREENS, POOL, STATE where they differ. The T112 "now in scope" list: reminders, first run native, settings completeness, the icon, failure states. Widgets, relations between things, long-term memory were not named in T112 and stay CUT by the lead's earlier decision (DL section 68), but T112 also says "everything not given up or taken out of the plan" goes into the roadmap, so these three are flagged in "contradictions".

Source shorthands: DL = `docs/decision_log.md` (section number), T/D = ledger section in `docs/eren/LEDGER.md`, OFE = `docs/OPEN_FOR_EREN.md` (history file, still the only home of some questions), POOL = `docs/POOL.md`, MC = `ios/reports/motion_coverage.md` "Eren's open visual items", IM = `docs/research/interaction_map_2026-12-06.md`, IS = `docs/research/integration_seams_2026-12-06.md`, WR = `docs/research/walk_review_2026-12-06.md`, EV = `docs/research/evals_2026-12-06.md`, FLOW = `sketches/flow/NOTES.md`, SC = `docs/SCREENS.md`, RT = `docs/ROUTE.md`, NX = `ios/NEXT.md`, HO = `docs/handoff/README.md`, REM = `docs/research/reminders_proposal_2026-12-09.md`.

Facts about what exists today that matter for many rows:
- Only `docs/research/reminders_proposal_2026-12-09.md` of the four T112 "where it went" files exists (untracked). `docs/research/key_cost_speed_2026-12-09.md`, `docs/research/plain_theme_refs_2026-12-09.md` and `sketches/plain/` do not exist yet. `docs/ROUTE.md` is still the 12-06 text, not rewritten.
- Core already has weekly fixed entries (`When.weekly`, op field `weekly`, `ios/OffloadCore/Sources/OffloadCore/Model.swift:44`). No notification, widget or EventKit code exists in `ios/` (grep).

---

## 1. Home and things

| # | Item | Source | State | Owner | What the lead could decide instead |
|---|---|---|---|---|---|
| H1 | Taps land a few points low after a talk | T80 #1; MC "T80 #1"; RT 1.4 | WAITS-FOR-HIM | Mac | The ring was removed (T85 #4); the capture (source frame under each tap, row moves 40 s after a turn) is on the phone since 64559ab. Lead reads the device capture from his normal use and closes the item if no tap-low event appears in a week of use |
| H2 | One 30-40 ms frame at every pop open (the pop's own build) | RT 1.3b; NX "Waiting for his yes" | WAITS-FOR-HIM | Mac | RT already says "acceptable to leave if the cause has no clean fix". Lead decides: add a frame meter to the Debug devlog during his normal use and read it, no device launch needed |
| H3 | Pop keeps its frames: the look after the flatten fix | RT 1.3 (on the phone since 48cf747) | BUILT-UNSEEN | Mac | - |
| H4 | The sentences inside a thing's pop need a copy pass in the header's voice | D51 #4; POOL "Controls and copy"; RT 1.6 | OPEN | lead | - |
| H5 | Overview rows look like rows and do nothing; a tap opens that thing | IM "behaviour that is his to decide" 1; DL 73 | OPEN | Mac | Already decided by the lead in DL 73 (rule 1: a tap opens a thing). Build it |
| H6 | The past: pieces in an open day squash and tick, then nothing happens (I1) | IM I1 | OPEN | Mac | - |
| H7 | The stage past's rows still wear the before-landing ring | D70 #19; POOL "Motion" | OPEN | Mac | - |
| H8 | Empty home: two layouts on the phone, A (Bant) and B (Başlığın yerinde), one to be deleted | T90 #1; SC A; RT 2.5; DL 73 ("the other layout is deleted", which one is not recorded) | WAITS-FOR-HIM | Mac | T90: "Sanırsam B olabilir... A'yı da beğendim". Lead picks B, deletes A, tells him |
| H9 | Empty home that grows into the app (0, 1, 3, 8 things) | D64 #14; T74 #5; HO "Empty home"; SC A | WAITS-FOR-HIM | lead, Mac | Build the sketch's (cb547e4) states, judge on the phone with the rest |
| H10 | The home's last line: always "Önceki günler" or name yesterday | OFE 3; `docs/research/past/proposal.md` | WAITS-FOR-HIM | lead | "Önceki günler" with no count (the proposal's reason: a count can expose a bad week; no guilt rule). STATE's lead review says the native line reads "Dün n şey kapandı": see contradictions |
| H11 | Header sentences (the voice of the line under the date) | STATE "More taste calls"; `docs/research/header_voice.md` | WAITS-FOR-HIM | lead | Adopt the proposal's lead-marked pick as built; he judges in use |
| H12 | Hold or tap to talk about a thing; tap-to-talk / hold-to-type on the bot | OFE 8; D1-22, D1-28; SPEC "no long-press" | WAITS-FOR-HIM | lead | IM rule 3: tap opens, hold exists in two places only. Tap the bot talks; the keyboard control on the stage types |
| H13 | Choice parts full width or small | OFE 7; D3-30 | WAITS-FOR-HIM | lead | Keep what is built (one bubble split into parts, EYE "Structure") |
| H14 | The opened thing says each fact once (two plain sentences, not label/value) | OFE 15 | WAITS-FOR-HIM | lead | Take the critic's version (two plain sentences) together with the copy pass H4 |
| H15 | "Bırak" or "Vazgeç" for dropping | OFE 16 | WAITS-FOR-HIM | lead | Keep "Bırak"; "Bugün değil" already names the not-now case |
| H16 | One counter per work: hours only for a spread work, steps become the day names | OFE 14; SWM | WAITS-FOR-HIM | lead | The critic's version; cheap to change |
| H17 | Is a navbar needed at all | M5-08; OFE (ledger section 2 item 10) | WAITS-FOR-HIM | lead | No navbar (EYE: no drawers); nobody found a use |
| H18 | Timed entries such as "19:00 Coffs" show on the day line and do nothing (not tappable, no reminder) | T112 #2; IM 1a "Day line entries: none" | OPEN | lead, Mac | Entries open their thing's pop on tap; reminders (R1) give them a function |
| H19 | A thing whose time passed rolls into today and reads "dün 15:00", never red | DL 69; NX (752e949) | BUILT-UNSEEN | Mac | - |
| H20 | Done, dropped and not-today never confused (three endings) | M6-05; OFE 7 old; DL 38 | BUILT-UNSEEN | Mac | In the skeleton and the pop's outcome contacts; no native judgement recorded |
| H21 | Past is one calm sheet, not a growing list | D1-24, D2-08; SC A "The past" | BUILT-UNSEEN | Mac | - |
| H22 | Caught-word highlight (text comes forward, bar with a gap, A "Aydınlık zemin" final) | DL 38 ("A Aydınlık zemin is final"); D17-05 | OPEN | Mac | No native trace found in the files read; Mac to confirm whether the stage's heard rows carry it |
| H23 | Equal widths of understood items; share row not narrower than rows | M4-13; T67 #1 (on the phone since 2bbf265) | DONE | Mac | - |
| H24 | Deadlines seen early: Sıra strip, calendar leaf, overview, no red | D13-38; D18-15, -16 | DONE | Mac | On the phone, no complaint recorded |
| H25 | Relations between things ("this, then that") as joined blocks, variants a, b, c, model field `after`, tool `link` | D70 #18; T66 #2; HO; DL 57 | CUT | lead | Cut by the lead from this version: RT stage 4 "Cut from this version", DL 68. It is his own idea; see contradictions |
| H26 | Widgets (deadline horizon, project progress); wait for the Apple membership | T74 #4 ("not now"); DL 33 "Later"; SC F "Widgets: cut from this version" | CUT | lead | Cut for this version by the lead; his own parking was "until the membership" which he may now get (T94, T110) |
| H27 | Achievements and healthy history views, location, journal version, calendar sync, public release | DL section 12 "Parked (after V1)" | CUT | lead | - |
| H28 | A step-task form | D18-08; OFE 18; DL ~732 ("step-task form is not built, pretty, says nothing") | CUT | lead | - |
| H29 | A question: may deadlines feed a last-minute habit (Yaklaşan) | D16-04; GAPS 8 | OPEN | lead | Decide no change: deadlines stay visible without pushing |
| H30 | Pop opened from a source that is not a thing shows a sentence and no choices | IM "to check" | OPEN | Mac | - |
| H31 | The strip's two sideways pans can both claim a drag (I11) | IM I11 | OPEN | Mac | Observe on the device first, as the map says |
| H32 | Mark and colour calibration: three mark pairs closer than the 0.07 measure (0.047, 0.059, 0.065) | T72 #1; DL 61; POOL "Worlds" | OPEN | lead | The measure is objective: retune per world to pass 0.07, tell him |

## 2. Talk and the agent

| # | Item | Source | State | Owner | What the lead could decide instead |
|---|---|---|---|---|---|
| T1 | A turn answers fast: he waits 4-5 s | T101 #3; RT 1.1; POOL "AI system" | OPEN | lead | Measured on the Mac: one request about 2.6 s is the floor (RT "The slow turn"); work is the first reaction, silence wait, streaming |
| T2 | Phone numbers for the slow turn (two Debug timestamps, log fix 2f45eb8) | RT 1.1 step 1; NX | BUILT-UNSEEN | Mac, lead | Numbers arrive from his next turns; nothing from him |
| T3 | Bot visibly reacts within 1 s of end of speech, thing placed within about 2.5 s | RT target | OPEN | lead, Mac | - |
| T4 | Stream the answer so the bot starts on the first tool call | RT "The slow turn" order 2 | OPEN | lead | Only if T3 is not met by cheaper changes |
| T5 | Remaining eval failures: c20 (a day taken from another clause), c24, a03 (offer in words) | EV "End of the day" | OPEN | lead | - |
| T6 | A date sent with no said words passes unchecked | DL 71 "Known and open" | OPEN | lead | - |
| T7 | Spoken range gaps: "dörde" as an end, "13'le 15 arası", "5 ile 6 kişi" read as a range | DL 72 "Known gaps" | OPEN | lead | - |
| T8 | "Haftaya salı" said on a weekend: two readings, the bot asks | OFE 19; POOL last row; EV 7 | WAITS-FOR-HIM | lead | The coming week's Tuesday is the plain reading, said back in the reply |
| T9 | Planning limits: day 08:00-23:00, at most 6 work hours a day, shares in half hours | OFE 20 (`ios/OffloadCore/README.md` "ASSUMED") | WAITS-FOR-HIM | lead | Keep as assumed; make them settable later only if he asks |
| T10 | "Daha az yaptım, 1 saat": does it close today's share and re-spread the rest | OFE 21 | WAITS-FOR-HIM | lead | Close today's share with the hours done, re-spread the remainder, say it in one line |
| T11 | Skipping one occurrence of a weekly entry ("yarınki fizik iptal") | PL scenario 50; OFE 22 | OPEN | lead, core | - |
| T12 | The 23 scenario items marked EREN DECIDES: the lead reads his choices from the page | D70 #21; T66 #1; POOL | OPEN | lead | His choices live in an artifact database, not in the repo; if unreadable, lead decides each by the EYE rules |
| T13 | Model tiers, supervisor idea, same cases on both models | D61 #7; D59 #5; POOL | OPEN | lead | - |
| T14 | AI design doc v2 by independent agents (what goes where in the prompt) | D61 #3; A62-06 | OPEN | lead | - |
| T15 | Questioner agent keeps asking: what can go wrong, what to measure, root causes | D61 #8; A62-12; `docs/research/ai_questions.md` | OPEN | lead | - |
| T16 | Processes after the architecture: testing, logging, improvement by evidence | D60 #5 | OPEN | lead | - |
| T17 | His many-day free-tool test read from the log | A62-09; RT 4.4 | OPEN | Mac, lead | Needs only his normal use, nothing asked |
| T18 | Re-test "anlamadım" and the talking assistant on the one agent | D51 #1, #5; POOL | OPEN | lead | Run as evals, not by him |
| T19 | Agent's questions, offers and proposals walked case by case as a user | SC B | OPEN | lead | - |
| T20 | Off-stage ask or proposal opens the stage over an open pop; two tours can overlap; held items placed with no tour | IS section 1 and 2 (UNDECIDED rows) | OPEN | Mac, kit | - |
| T21 | A half-typed sentence is not sent when he leaves the app | DL 69; IS #7 | OPEN | Mac | Decided in DL 69; the compile brief (bfd1028) did not list it |
| T22 | A phone call or audio interruption while listening sends the half sentence | IS section 6 | OPEN | Mac | On interruption, stop and keep the words on the stage unsent |
| T23 | Conversation is not persisted: a rerun short answer ("evet") runs without its question | IS section 1 "App killed mid-turn" | OPEN | kit | - |
| T24 | An offer left by speaking returns at every `.appeared` that day | IS section 3 | OPEN | kit | - |
| T25 | A turn can wait for minutes (90 s per request, 9 rounds), no upper bound shown | IS section 1 | OPEN | kit | A turn-level deadline |
| T26 | Mixed Turkish and English in one utterance: speech is heard in one locale | IS section 7 | OPEN | lead | - |
| T27 | Silence windows (1.8 s adaptive) may cut him mid-thought | IS section 6; POOL "Dictation" (D51 #3) | BUILT-UNSEEN | Mac, lead | Read `sinceLastWordMs` from the log later |
| T28 | Ticks mix with his music; listen sound before the mic; his check that music keeps playing | T75 #1; POOL; MC "Sound" (a37125b) | WAITS-FOR-HIM | Mac | Accept the ambient session as built; treat as passed unless he complains |
| T29 | Speech permission text: iOS shows "sent to Apple" above the app's on-device line | `ios/BUILD_LOG.md` Notes 2; STATE (old) UNVERIFIED 3 | OPEN | Mac, lead | Check whether SpeechAnalyzer needs that authorization at all; wording goes into Hakkında (S5) |
| T30 | Stage choices (Evet, Hayır, Bırak, Kabul) have no outcome contact; the same in a pop have (I5) | IM I5 | OPEN | Mac | - |
| T31 | Stage bot in the thinking phase squashes and ticks, does nothing (I3) | IM I3 | OPEN | Mac | - |
| T32 | Return key in the stage field is neutral, not system blue (W6) | WR W6; SESSION_MESSAGES (a5fb820) | BUILT-UNSEEN | Mac | The tint was not possible by public API; neutral instead |
| T33 | Bot greeting and general status on the stage; does the button always sit bottom right or move | D70 #20; POOL "Bot" | WAITS-FOR-HIM | lead | Bot rests at its corner and travels; the opening line stays the in-app offer; no status report |
| T34 | A five-minute first step offered when he starts or taps a thing | D64 #18; POOL (AI) | OPEN | lead | - |
| T35 | Coming back after days: a flowing conversation, grouped suggestions | DL 56; Offers ("passed while away") | BUILT-UNSEEN | kit | - |
| T36 | The agent's memory about him: jobs, routines, people; visible and deletable | DL 56 "memory is about him"; DL 55 | CUT | lead | Cut from this version by the lead (DL 68, RT stage 4); his own decision was DL 56. Settings row "Bildiklerim" to be hidden (S3). See contradictions |
| T37 | Mood and tiredness used quietly in general terms | DL 56 | CUT | lead | Goes with T36 |
| T38 | Burst capture (holding a fast dump unplanned) | DL 56 "Rejected" | CUT | - | His rejection (D64) |
| T39 | A personal day boundary | D64 #12; DL 56 "Not touched" | CUT | - | His words: risky, leave it |
| T40 | Voice replies from the bot | DL 49 | CUT | - | "dropped, not deferred" |
| T41 | Fine-tuning Haiku; other providers (DeepSeek, OpenAI) for cost | T41-02; DL 49, 55 | OPEN | lead | Parked until real users exist; no action |
| T42 | The key's cost: can it really be made possible, measure, optimise, raise budget if needed | T112 #3; study `key_cost_speed_2026-12-09.md` (not in tree) | OPEN | lead, Mac | Stay inside the $20 test cap for evals (DL 70, 73); relay costs go to L3 |
| T43 | Eval cases from his failed sentences (duşu dünden kaldır, burs formu, duplicate Duş, three actions in one breath) | D59 #2, #3, #7, #8; POOL | DONE | lead | In `ios/OffloadKit` evals (73 cases, 70 pass); listed for completeness |
| T44 | "Bu yanlıştı" developer mark on the last turn; stage shows earlier exchanges | POOL; MC (15ca3a3) | BUILT-UNSEEN | Mac | - |
| T45 | Evidence and eval logs survive installs | D61 #4; A62-11; `ios/reports/evals_2026-12-06/` | DONE | Mac | Scorecards committed as aggregates (f408290) |

## 3. Bot

| # | Item | Source | State | Owner | What the lead could decide instead |
|---|---|---|---|---|---|
| B1 | Presence at rest: float, squash, livelier gaze, rare idles, softer shadow; no size change | T71 #1-3; D70 #16; HO "Bot presence"; `ios/reports/rest_rig.md` | WAITS-FOR-HIM | Mac | Apply the proposal's numbers behind no size change; he judges on the phone like any build |
| B2 | Bot gestures, round 6: props enter and leave naturally, never by lying down; the coffee pour not from nothing | D79 #1-5; D81 #8, #9; STATE "held, unsent" | OPEN | lead | Send the held brief |
| B3 | Bot reactions in the app (coffee, laptop, magnifier, thinking cloud, listening, ferah, carry by pushing): a prop system in the rig | HO "Bot reactions"; POOL | OPEN | Mac | After B2 |
| B4 | When each reaction plays (trigger per reaction) | POOL "Bot" last row; HO | OPEN | lead | Lead writes the trigger table |
| B5 | "What happened to the bot?" liveliness step by step; show him the earlier study | D54 #9; D53 #13; A55-06; D52 #1 | OPEN | lead | Parked with B1 |
| B6 | Character: personality, name, colour; never drops the assistant job | D52 #1, #2; POOL | OPEN | lead | Character sheet stays in the prompt as is |
| B7 | Name for the bot: he gives it; no examples; asked in the first run, changeable in Settings > Bot | DL 63, 66; T88 #6 | DONE | lead | Settings name field exists; first-run part is F5 |
| B8 | Bot drawn at the display's rate; developer switch "Bot 30 Hz" to compare, to be deleted after his word | T97 #1; RT stage 0 (a976363) | BUILT-UNSEEN | Mac | Delete the switch at release (L11) |
| B9 | The bot carries a new thing to its place (the placing tour in four cases) | T97 #2; RT 1.2 | BUILT-UNSEEN | Mac | - |
| B10 | No hands, no bending toward the viewer, no accessory | DL 58, 60; D70 | CUT | - | His rule (T73 #11 hands "could return" was overruled by DL 58) |
| B11 | Bot growing on the stage | T85 #1; DL 62 | CUT | - | His rejection |
| B12 | Bot always on top; roaming less scripted; line sideways and leaves after 8 s | T67 #2; D59 #21; MC | BUILT-UNSEEN | Mac | - |
| B13 | Bot eye may blink or react, never stay squinted; moods from posture | EYE message 27, 29 | DONE | - | Rule recorded |
| B14 | Bot colour and form customised by him (in the plain world; the clay bot stays in the textured worlds) | T112 #7; DL 73; OFE 17 | OPEN | lead, Mac | Part of W1 |
| B15 | Old bot eyes reaching beyond the circle as an icon test | D79 #7 | OPEN | lead | One test inside the icon round, not adopted |
| B16 | Offline mood trigger | GAPS 15 | OPEN | lead | Maps to the held-words display (G2) |

## 4. Motion

| # | Item | Source | State | Owner | What the lead could decide instead |
|---|---|---|---|---|---|
| M1 | About 55 rows "on the phone since <commit>" not yet judged (morph engine, pops, strip, overview, stage column, picker, light, sound...) | MC whole table | BUILT-UNSEEN | Mac | Treat as accepted unless he reports, as RT "How the route stays adaptable" allows |
| M2 | Every other transformation: corners, colours, sizes, growth | A55-08; D51 #15; POOL | OPEN | Mac | - |
| M3 | Device perf: 120 Hz holds in light, idle, scroll, strip; tour, stage, live rig, finger scroll, fullness drag not measured | NX; RT 1.3b; POOL | WAITS-FOR-HIM | Mac | In-app frame meter in the devlog during normal use |
| M4 | Curved light GPU cost unmeasured on the phone | DL 61; MC "Worlds 4" | OPEN | Mac | Same meter as M3 |
| M5 | Light keeps one settle impulse at a time | NX; POOL | OPEN | Mac | - |
| M6 | Light's tilt reaction not built | D64 #5; POOL | OPEN | Mac | - |
| M7 | Light follows his voice both ways (attack 0.05 s, release 0.22 s); "voice not yet heard on the phone" | T91 #7; MC | BUILT-UNSEEN | Mac | - |
| M8 | Six TEMP values awaiting tokens (bot line gap, held scale, touch haptic, long-press hold, pop bot still, a stale comment) | POOL "Motion" | OPEN | lead | - |
| M9 | Reduce Motion: change of world dissolves in 0.2 s, not run on a device | MC "Worlds 5 RM" | BUILT-UNSEEN | Mac | - |
| M10 | Colours maybe pale; tune with use | D51 #13; POOL | OPEN | lead | Revisit while building Sade (W1) |
| M11 | Interaction rules (tap opens, tap outside closes, hold in two places, same press everywhere, outcome contact everywhere) written as decisions | IM "The lead's reading" (rules "proposed") | OPEN | lead | Record them in the decision log as decided |
| M12 | I2: rows squash while the world picker is open and the pop is locked; day bar scrub and sheets not locked | IM I2 | OPEN | Mac | - |
| M13 | I4: "Geri al", day cells and the export row answer without the common press | IM I4 | OPEN | Mac | - |
| M14 | I6: the pop cannot be closed by VoiceOver escape | IM I6 | OPEN | Mac | - |
| M15 | I7: the hold on the bot gives nothing at the moment settings opens | IM I7 | OPEN | Mac | One selection haptic at the mark |
| M16 | I8: name and key fields ignore Return; "Dene" can be tapped again while checking | IM I8 | OPEN | Mac | - |
| M17 | I9: Bildirimler example chips look like buttons and do nothing | IM I9; WR W7 | OPEN | Mac | Resolved by S3/S4 |
| M18 | I10: `RowView` keeps a `pressed` state nothing sets | IM I10 | OPEN | Mac | Delete it |
| M19 | A slow tap on the bot (over 0.5 s) opens settings instead of listening | IM "behaviour his to decide" 2 | WAITS-FOR-HIM | Mac | Keep; lengthen the hold only if it happens to him |
| M20 | Settings has no visible entry on the home; the gear exists only on the stage's wait bar | IM "behaviour his to decide" 3; DL 59 | WAITS-FOR-HIM | lead | The first run teaches it once (FLOW "Later pointers"); the footnote inside Settings stays |
| M21 | Tap ring removed, tapped dot gone; morph engine, top fade, overview lock and the rest of D49-D70 visual list | T85 #4; MC | DONE | Mac | - |

## 5. Worlds and themes

| # | Item | Source | State | Owner | What the lead could decide instead |
|---|---|---|---|---|---|
| W1 | "Sade": a plain world close to native iOS 26 (Liquid Glass or plain standard components), follows the phone's light and dark, not pure black and white, components in the bot's colour; default world; bot colour and shape his to choose | T112 #5, #7, #10; DL 73 | OPEN | lead (study), then Mac | `sketches/plain/` does not exist yet. Lead decides the look from the references |
| W2 | The app is no longer dark only; CLAUDE.md's first line updated when the world is on the phone | DL 73; CLAUDE.md line 1 | OPEN | lead | - |
| W3 | Ground grain and light as in Eatmap's new design system (menus, glass, grain, light in the ground); asked from its lead, principles only | T112 #5; SESSION_MESSAGES last row | OPEN | lead | Waiting for the Eatmap lead's reply; proceed without it if none comes |
| W4 | Research the ChatGPT dots and Grok's bot as hints; collect images outside the public repo; use his Chrome if needed | T112 #6; `plain_theme_refs_2026-12-09.md` (not in tree) | OPEN | lead | Web research only. His computer cannot be attached from the cloud (ledger T112 #6); "truly his" only if he wants his own Chrome used |
| W5 | Settings and the picker in Sade use standard components; in other worlds our own parts | T87 #1 vs T112 #5 | OPEN | lead | Decide: Sade uses system controls, clay worlds keep own parts. See contradictions |
| W6 | Wood world: olive end must go, a different third stop, slider from çam gölgesi to yosunlu orman; dense; texture proof accepted as a direction | T72 #2; T90; T92; T93; HO "Worlds: wood"; WORLDS "Wood is not approved" | OPEN | lead (maker) | Not handed over; lead makes round 8 and hands it |
| W7 | World picker and fullness slider: his report; a true continuous passage; gestures, step button, dots, "Tamam" | T72 #3; T87-T91; SC D; MC (0af01e4) | BUILT-UNSEEN | Mac | - |
| W8 | Water froze after the slider in the sketch; prove the native picker does not hang on water | T88 #3 | OPEN | Mac | - |
| W9 | Curved light for the sea world: judged in use | D59 #26; A62-07; MC (bce1f4c) | BUILT-UNSEEN | Mac | - |
| W10 | Each world a real wow, not a tweak: confirm | D52 #5; POOL | WAITS-FOR-HIM | lead | Treat stone and water as confirmed (he likes where the app goes, D70 #23) |
| W11 | Purple and green worlds half-done | A62-02; POOL | CUT | lead | POOL: "parked (superseded by the three materials)" |
| W12 | Greys, forest shade with leaf shadows, sky theme (probably not) | D57 #6, #7; A62-05, -08; POOL | OPEN | lead | Parked; revisit after Sade |
| W13 | Showing the world picker in a video or in onboarding | T72 #4; POOL | OPEN | lead | Part of the first-run board (F6) |
| W14 | Ideas parked in the idea pool: Kil as its own concept, Tolan-like pastel, mist and sand, Bas konuş pull-up panel, life-area page | `docs/idea_pool.md` | OPEN | lead | - |
| W15 | The sideways swipe belongs to onboarding and settings, not to the home | DL 52 | DONE | - | Rule kept |
| W16 | The picker: bot and props colour hitch on a swipe; page must not move | T91 #4, #5 | BUILT-UNSEEN | Mac | Not listed as fixed in MC; Mac to confirm |
| W17 | Mood-slider theme system | D15-04; DL 34 "Later" | DONE | - | Replaced by the fullness slider (DL 57, 61) |

## 6. Settings

| # | Item | Source | State | Owner | What the lead could decide instead |
|---|---|---|---|---|---|
| S1 | Settings native in the app's own parts: root, Ortam, Bot, Bildiklerim, Bildirimler, Ses ve dil, Verin, Geliştirici | T87 #1; DL 60, 65; SC C; MC (77215ee) | BUILT-UNSEEN | Mac | - |
| S2 | Settings look pass: one variant with mixed squares and thin bars | D81 #1-3; POOL "look message held, unsent"; SC C | WAITS-FOR-HIM | lead | SC: only if he asks. Lead decides: no separate look pass; settings take Sade's look (W1) |
| S3 | "Bildiklerim" hidden until memory exists | DL 73; SC C | OPEN | Mac | - |
| S4 | "Bildirimler" becomes real with reminders, hidden until then | DL 73; SC C; REM (6) | OPEN | Mac | - |
| S5 | New page "Hakkında": version and build stamp, what leaves the phone and to whom, feedback, privacy | DL 73; SC C | OPEN | lead (texts), Mac | Lead writes the texts from the code facts |
| S6 | Key page: help for a stranger ("what is a key, where do I get one") | SC C; WR W8 | OPEN | lead | Depends on L3 (own key or relay) |
| S7 | Visible Claude key row outside the developer page | POOL last-but-one row | DONE | Mac | Key page is under Settings > Bot in Release (IS section 8) |
| S8 | "Delete everything" reachable outside developer | RT 2.4; SC C "Verin" | BUILT-UNSEEN | Mac | - |
| S9 | Geliştirici absent in Release builds | SC C | OPEN | Mac | Audit was "running" on 12-06; Release builds again since 24e32b6 |
| S10 | Display language against the phone's language and speech language not stated | SC C "Ses ve dil"; IS section 7 | OPEN | lead | The bot answers in the language he spoke; dates follow the app localization |
| S11 | Export: format and where it goes | SC C "Verin"; RT 4.3 | OPEN | Mac | - |
| S12 | Every control does what it says; dead controls resolved | T112 #2; DL 73 "finished" | OPEN | lead | Audit list from IM LIST 2 and SC C |
| S13 | Settings entry: stage's resting bar plus a long press on the bot | DL 57, 60; SC C "Entry" | BUILT-UNSEEN | Mac | - |
| S14 | Settings in the plain world follows the phone's appearance | DL 73 | OPEN | Mac | Part of W1 |
| S15 | Hold-to-erase has only its sentence as affordance; 1.5 s with no haptic | IM list 1 #9, LIST 2 | OPEN | Mac | - |

## 7. First run

| # | Item | Source | State | Owner | What the lead could decide instead |
|---|---|---|---|---|---|
| F1 | The whole first run native: nothing missing, every step complete and flawless | T112 #4, #11; RT 3.2; SC E | OPEN | Mac | - |
| F2 | His verdict on first-run board round 3 (published 12-06, unjudged) | FLOW "Round 3 state"; HO "First run"; SC E | WAITS-FOR-HIM | lead | DL 73: the lead decides open questions from the records; accept round 3 as the spec |
| F3 | Step 1 and 2: does the bot wake at his touch or by itself | FLOW "Open question for Eren"; SC E | OPEN | Mac | DL 73 already decided: at his touch. FLOW and SC still list it as open |
| F4 | Step 3: the wordless show (said, taken, carried, placed) | T86 #4; SC E | OPEN | Mac | - |
| F5 | Step 4: a name for the bot, a blank, no suggestions, user's name not asked | T86 #5; T88 #6; DL 63, 66 | OPEN | Mac | - |
| F6 | Step 5: the world picker with its nudge; "Tamam" only after one swipe | T88 #4; DL 66; SC D "(to confirm)" | OPEN | Mac | - |
| F7 | Step 6: microphone then speech recognition, politely; refusal gives "try again" or "skip"; Turkish model may need a download | T86 #6, #8; DL 63; SC E | OPEN | Mac | - |
| F8 | Step 7: the first thing; Step 9-10: the empty home that grows | SC E; H9 | OPEN | Mac | - |
| F9 | Step 8: the key at the moment of need, "Sonra" loses nothing | T86 #9; FLOW; SC E | OPEN | lead, Mac | With a relay (L3) this step disappears; decide L3 first |
| F10 | First run plays again after "delete everything" | SC E last row; DL 73 | OPEN | Mac | Decided in DL 73: yes, from step 1 |
| F11 | The app's first look is the plain world, black or white by the phone, then the other worlds in the picker | T112 #10; DL 73 | OPEN | lead, Mac | - |
| F12 | Onboarding's own strings do not exist ("Atla", "Tekrar dene", the bot's asks); lines are two sentences, rule says one line | FLOW "Gaps noticed"; SC S5; DL 63 | OPEN | lead | - |
| F13 | Every animation crafted (birth, lights); skeleton-form pass owed | T76 #5; T88 #2; DL 59; HO | OPEN | lead, Mac | The b/w whiteboard counts as the skeleton form; craft is the Mac's build |
| F14 | Tour should be engaging, warmer; "the user builds the app step by step" as the spine | T86 #12, #14; DL 63 | OPEN | lead | - |
| F15 | Sound at the first run and at a change of world (birth, settle) | T75 #1; HO "Sounds"; POOL | WAITS-FOR-HIM | lead | Silent by default as the sketch has it; only the existing contact sounds play |
| F16 | "First thing by doing: look at it later" | T86 #10 ("held") | OPEN | lead | Fold into F4 |
| F17 | Launch screen matches the first frame | SC F | OPEN | Mac | - |
| F18 | Permission dialog texts read as a stranger, both languages | SC F | OPEN | lead | - |
| F19 | Cold install on a clean phone reaches a first held thing with no help (the stage 3 gate) | RT stage 3 gate | OPEN | Mac | - |
| F20 | Research of the strongest onboardings | T86 #13; `docs/research/onboarding.md` | DONE | lead | - |
| F21 | Vertical gesture discovery: a step button on the left, dots centre, "Tamam" right | T91 #6; DL 67 | BUILT-UNSEEN | Mac | - |

## 8. Things going wrong

| # | Item | Source | State | Owner | What the lead could decide instead |
|---|---|---|---|---|---|
| G1 | Failures designed as one set: what he sees, what he can DO after each line (no network, key missing or rejected, mic or speech refused, a turn fails, a long silence) | RT 3.3; SC B, S5; T112 #4 | OPEN | lead writes, Mac builds | - |
| G2 | What he sees while words are held and when they land; held count visible outside Debug | DL 69; IS #9 and section 8; SC B | OPEN | lead, Mac | A quiet count on the bot's line |
| G3 | Set-aside words ("Tam anlayamadım" dismissed) are shown nowhere | IS #9 | OPEN | kit | - |
| G4 | Key failures offer "Anahtarı aç" (W1); speech-refused line opens the phone's settings (W2); helper text size (W5) | WR W1, W2, W5; SESSION_MESSAGES (a5fb820) | BUILT-UNSEEN | Mac | - |
| G5 | The eleven failure lines and five speech lines never seen together | SC B | BUILT-UNSEEN | Mac | 144 walk shots exist (`ios/reports/walk_2026-12-06/`) |
| G6 | Second pass of the walk review: stage acts at three loads, gallery, English | WR "Open after this pass" | OPEN | lead | - |
| G7 | Write fails (disk full, locked) leave no sign | IS section 4 | OPEN | Mac | - |
| G8 | App to background mid-turn: whether the request survives | IS section 1 | OPEN | Mac | Observe in the devlog |
| G9 | No upper bound shown for a long wait | IS section 1 | OPEN | kit | See T25 |
| G10 | Locked-phone launch writes an empty file over his things (IS #1) | IS #1; DL 69; NX (bfd1028) | BUILT-UNSEEN | kit, Mac | Trigger on iOS 26 still UNKNOWN |
| G11 | Delete everything while a turn is in flight; export file left behind | IS #4, #10; DL 69 | BUILT-UNSEEN | kit, Mac | - |
| G12 | A stuck "thinking" after an offline item; held retry while its stage is open | IS #5, #8 | DONE | kit | RT 1.7: kit and core done with failing tests first |
| G13 | Undo reaches an old add after a reply; "Geri al" leaves after 2 minutes | IS #3; DL 69 | BUILT-UNSEEN | kit, Mac | - |
| G14 | A file from an older build keeps its things | IS #6; DL 69 | BUILT-UNSEEN | kit | - |
| G15 | Bildirimler dead switch and faded example buttons | WR W7; SC C | OPEN | Mac | See S4 |
| G16 | Bottom blurred zone swallowed taps | D49 #4 | DONE | Mac | MC: taps work 94 pt from the bottom |
| G17 | Phone outside Istanbul's time zone | IS section 5; DL 69 "Open" | OPEN | core | See R10 |

## 9. Reminders and days

| # | Item | Source | State | Owner | What the lead could decide instead |
|---|---|---|---|---|---|
| R1 | Things with a time come back to him (the smallest reminder that fits "no guilt") | T112 #2; DL 68; RT 4.1 ("its shape is his"); REM | WAITS-FOR-HIM | lead, Mac | DL 73 gives the lead the decision: adopt REM (fixed entry 30 min before, a plain timed thing at the hour, one morning line for deadlines today or tomorrow, local notifications only) |
| R2 | Default lead time: 15, 30 or 60 minutes; weekly entries silent by default | REM "Weakest points" 1 and 2 | WAITS-FOR-HIM | lead | 30 min, changeable by three steps on the Bildirimler page; weekly silent unless he asks |
| R3 | Notification actions ("Kapat", "Sonra"), tap opens that day with the thing highlighted, delivered ones cleaned on open | REM (4), (5) | OPEN | lead, Mac | - |
| R4 | Permission asked once, in context, after the first turn that places a timed thing | REM (7); OFE tail ("asking notifications OFF at install and offered once in context") | OPEN | lead, Mac | - |
| R5 | `remindMinutes` field and `remind_said` agent tool | REM (9) | OPEN | lead (kit, core) | - |
| R6 | Asking notifications ("the programme changed", "you missed") | DL 47; T39-02 | CUT | lead | REM (6): "Cut for this version"; the in-app offer on opening stays. REM is a proposal, not yet a decision |
| R7 | Days roll over, what was not done is carried without red or blame; scenario run over seven fake days | RT 4.2; DL 69 | OPEN | lead, Mac | The roll is built (H19); the seven-day run is not |
| R8 | App open across midnight: settle and offers only on `.appeared`; send on day change | IS section 5 | OPEN | Mac | - |
| R9 | Time zone follows Istanbul, not the phone | IS section 5; DL 69 | OPEN | core | Follow the phone's zone |
| R10 | Repeating things (sport every Tuesday), "drink water every hour": a form for them | OFE 4, 18; D16-25; PL scenario 23 | WAITS-FOR-HIM | lead | Weekly fixed entries exist in core; add "every week" as a speakable shape; never streaks or missed counts. Hourly habits stay out |
| R11 | Routines: weekly schedule in the first version | OFE 9, 22; PL scenario 45 | DONE | core | Weekly fixed entries are in core; the surface that shows and uses them is H18 |
| R12 | Calendar side beyond the shape line; Apple and Google calendar import | OFE 9; DL section 12; PL 49 | CUT | lead | Parked after V1 (DL 12) |
| R13 | Capture from outside the app (lock screen, Action Button) opens straight into listening | PL scenario 11 | OPEN | Mac | An App Intent for "listen"; no account needed |
| R14 | A deadline passed and the thing is not done: stated plainly, no red, the bot asks once | PL scenario 34 | BUILT-UNSEEN | kit | Via the rolled-thing reading (H19) |

## 10. Data and privacy

| # | Item | Source | State | Owner | What the lead could decide instead |
|---|---|---|---|---|---|
| D1 | His data survives update, reinstall, a full disk; tests on the destructive paths first | RT 4.3 | OPEN | Mac | - |
| D2 | An export he can keep | RT 4.3; SC C | OPEN | Mac | See S11 |
| D3 | Privacy text: what leaves the phone (speech to Apple or on-device, text to Anthropic), feedback channel | RT 5.4; SC C "Hakkında" | WAITS-FOR-HIM | lead | Publish the lead's draft that states code facts only; it is his only if he wants it changed |
| D4 | Privacy manifest reason | NX (95954a4); `ios/Offload/Offload/PrivacyInfo.xcprivacy` | BUILT-UNSEEN | Mac | - |
| D5 | Old PNG frames in git history to be cleaned before the repo goes public | STATE "older notes" | WAITS-FOR-HIM | lead | Keep the repo private until release; if it must go public, start a clean repo from the tree, no history rewrite |
| D6 | Ten real recorded sentences for the speech-to-text test | OFE 10; `docs/research/speech_to_text.md` | WAITS-FOR-HIM | lead | Read heard-versus-placed from the devlog in his real use; truly his only for a voice sample |
| D7 | Speech engine choice: Apple's on-device recogniser against a Whisper-class model | DL 42; `docs/research/tech_ai_dictation.md` | OPEN | lead | Stay with Apple's; no comparison until a real miss rate is seen |
| D8 | The API key never in repo, logs or messages; Keychain in the app; test key on the Mac only | DL 50, 70 | DONE | - | - |
| D9 | Full logs only on the phone, never in the repo | DL 55 | DONE | - | - |
| D10 | The trace is written twice (snapshot and meter) | IS #6 | OPEN | kit | - |
| D11 | A better arrangement than a key typed by hand (a proxy) | DL 50 "later decision" | OPEN | lead | See L3 |

## 11. Release

| # | Item | Source | State | Owner | What the lead could decide instead |
|---|---|---|---|---|---|
| L1 | Apple Developer Program (money; the form says "contact us") | RT 5.1; T94; T110 #3 | WAITS-FOR-HIM | - | Truly his: money and account |
| L2 | Personal Team signing: a profile lasts 7 days, the app stops opening until a newer build is installed; last known expiry 2026-12-06 23:55 | RT "A date that matters"; NX "SIGNING"; SESSION_MESSAGES 12-09 | OPEN | Mac | Install state since 12-07 unknown (Mac disconnected); the app may not open on his phone now |
| L3 | How other people get an AI key: each brings their own, or a small relay with his key and a limit | RT 5.2; DL 50, 55; SC S9; T112 #3 | WAITS-FOR-HIM | lead | Design the relay and its per-person cap now; asking him only for the account and the recurring cost (DL 73) |
| L4 | Production model: Haiku 5.5 or Sonnet 5.5 on the same cases, cost per day of use | DL 56; RT 5.3; EV | WAITS-FOR-HIM | lead | Measure both on the fixed kit; with a raised budget (T112) keep Sonnet for him, Haiku for strangers via the relay |
| L5 | Feedback channel | RT 5.4 | OPEN | lead | Share-sheet export of a note and the devlog to himself first |
| L6 | Five first testers and what to ask them | RT 5.5 | WAITS-FOR-HIM | lead | Truly his: his people. Lead writes the test script |
| L7 | TestFlight or store page: name, subtitle, description, screenshots, what to test | SC F | OPEN | lead | After L1 |
| L8 | App icon: refinement (glance, taller eyes, small in-plane tilt, the old-eyes test); default, dark, tinted | D79 #6-9; D81 #6, #7; DL 60; HO "App icon" | WAITS-FOR-HIM | lead, Mac | SC F "one sheet". Pick the refined default from his words ("rising from the bottom is very good") |
| L9 | Alternate icons per world | D79 #9; DL 60 | OPEN | lead, Mac | Later in the set |
| L10 | A provisional icon is on the phone | `ios/BUILD_LOG.md` "App icon"; MC (997c7f3) | BUILT-UNSEEN | Mac | - |
| L11 | Remove debug-only switches before release ("Bot 30 Hz", canned transport, probes) | RT stage 0; IS section 8 | OPEN | Mac | - |
| L12 | Reduce Motion everywhere, text that grows, VoiceOver names on the main controls | RT 3.4 | OPEN | Mac | An audit list first |
| L13 | Turkish and English both complete | RT 3.5 | OPEN | lead | String audit against the tokens |
| L14 | Release build facts, full suites at low load, warnings, bundle id (today passed on the command line, project says `com.example.offload`) | NX; `ios/BUILD_LOG.md`; STATE | OPEN | Mac | - |
| L15 | The `main` branch for pull requests | OFE 1; GAPS 22 | WAITS-FOR-HIM | lead | Truly his: a permission. Not needed for release; keep one branch |
| L16 | Public or commercial release | DL 3 ("out of scope"); DL 12 | CUT | - | Personal first, a few close people by TestFlight |
| L17 | Spending beyond the $20 test key cap and anything with a recurring cost | DL 70, 73; T112 #3 | WAITS-FOR-HIM | - | Truly his: money |

## 12. Process and records

| # | Item | Source | State | Owner | What the lead could decide instead |
|---|---|---|---|---|---|
| P1 | Rewrite `docs/ROUTE.md` as the roadmap to a complete app; work it; improve it with findings | T112 #1, #4, #11; DL 73 | OPEN | lead | The ledger says it "is rewritten"; the file is the 12-06 text |
| P2 | `docs/STATE.md` top is stale (says ledger at T101, DL at 68, "Dark only", "worlds picker not in the app" next to its own correction) | STATE "READ THIS FIRST" | OPEN | lead | - |
| P3 | `docs/POOL.md` has rows that are done or contradicted (settings look "held, unsent", first-run sketch "not seen", key row outside developer) | POOL | OPEN | lead | - |
| P4 | `docs/eren/LEDGER.md` header counts (502 rows, through D21) and sections 1 and 2 (LOST, at risk, open) are from 11-28/29 | LEDGER head | OPEN | lead | Refresh once, by agent |
| P5 | `docs/handoff/README.md` says the stage bot is 1.5 times (BUILT, 7c9cdd4); T85 #1 withdrew that | HO "Bot on the stage" vs DL 62 | OPEN | lead | Fix the row; add Sade, first run, reminders |
| P6 | `CLAUDE.md` rules: "dark only" and "ask Eren... one at a time" differ from DL 73 | CLAUDE.md; DL 73 | OPEN | lead | Update when Sade is on the phone (DL 73 says so) |
| P7 | Decision log lacks the second-brain and edkOS decisions (T106 #3, T108 #5) and the side quest (T111) | T106-T111; grep finds "edkOS" only in LEDGER and METHOD_NOTES | OPEN | lead | Record them |
| P8 | Install the vault on his Mac; waits for his word that it is installed | T109 #2 | WAITS-FOR-HIM | - | Truly his: his Mac, his paste. Not Offload's product |
| P9 | Repository question for the brain, "to be talked over again" | T107 #5 | WAITS-FOR-HIM | lead | Keep the vault local to the Mac until a need shows |
| P10 | Hand-offs list kept current; CONTENT_LOG current; media log per installed build | T82 #2; T83 #5; D61 #6; POOL "Logs" | OPEN | lead (cheap agent), Mac | - |
| P11 | His animation error list is awaited | T50 #2; POOL | WAITS-FOR-HIM | - | MC's table and the parity numbers replace it; close the row |
| P12 | Review hub page (`sketches/review/`) stale since the skeleton v2 | D19-03; STATE | OPEN | lead | Rebuild only if more than two studies wait; else drop |
| P13 | Turkish notes view in every sketch (CLAUDE.md) versus D16-29's wish to drop it | CLAUDE.md; GAPS 2 | OPEN | lead | Keep: CLAUDE.md demands it |
| P14 | Everything he cannot be spared (money, accounts, only-his-eye verdicts) collected in one list in the roadmap, never asked one by one mid-work | DL 73; T112 #9 | OPEN | lead | - |
| P15 | Parallel agents; hard work to Opus or Fable by scope | T112 #12 | DONE | lead | Standing rule |
| P16 | Eatmap's design system principles for the plain theme; reply not recorded | SESSION_MESSAGES last row | OPEN | lead | - |
| P17 | The Mac session reachable? record shows disconnected since 12-07 | SESSION_MESSAGES 12-09 | OPEN | lead | - |
| P18 | The small side-quest app (its own repository, a local session) | T110 #2; T111 | OPEN | - | Not Offload's product; Offload answers when asked |

---

## Contradictions found

1. **Dark only versus "Sade" that follows light and dark.** CLAUDE.md line 1 ("SwiftUI, dark only"); STATE "Working rules" ("Dark only, flat clay"); DL 52 ("Every world stays dark"); against T112 #10 and DL 73 ("no longer dark only"). Newest wins; CLAUDE.md is to change when Sade is on the phone.
2. **Settings in our own system versus near-native.** T87 #1 and DL 65 ("Ayarlar kendi tasarım sistemimiz olmalı. Biz bir kere Apple'ın sisteminden koptuk"); SC C ("in the app's own controls"); against T112 #5 ("normal liquid glass... standart düz bir UI bileşenleri"). Row W5.
3. **Memory.** DL 56 decides a visible, deletable memory about him; DL 68 and RT stage 4 cut long-term memory; SC C asks to hide "Bildiklerim"; T112 #2 says "every feature we may need". Rows T36, S3.
4. **Empty home.** SC A and RT 2.5 and STATE ("empty home: A or B") say his pick; DL 73 says the clock page is decided and "the other layout is deleted" without naming which of A and B; MC shows both layouts are clock pages. Row H8.
5. **First run: wake at touch.** DL 73 decides it; FLOW "Open question for Eren" and SC E still ask it. Row F3.
6. **The home's last line.** `docs/research/past/proposal.md` (always "Önceki günler", no count) and OFE 3 (open); SPEC Home 6 and STATE's lead review ("Dün n şey kapandı") say the built line names a count. Row H10.
7. **Relations, widgets, memory cut by the lead, but the first two are his ideas.** D70 #18 ("direction is his own") and T74 #4 ("not now, no membership yet"); against DL 68 and RT stage 4 ("Cut from this version"), SC F; and T112 ("every detail not given up or cut"). Rows H25, H26.
8. **Who decides the reminder's shape.** RT 4.1 and DL 68 say "its shape is his word"; DL 73 gives the lead every decision except money, accounts, and verdicts of his eye. Row R1.
9. **Bot on the stage: 1.5 times.** HO "Bot on the stage: BUILT 1.5x (7c9cdd4)"; against T85 #1 and DL 62 (withdrawn) and MC "T85 #1 on the phone since 7b6efec". Row P5.
10. **Roadmap said to be rewritten.** LEDGER T112 #1 and #4 ("`docs/ROUTE.md` is rewritten", study files named); the tree has the 12-06 ROUTE and only one of the three named research files. Rows P1, W1, W4, T42.
11. **STATE contradicts itself.** "The real world picker is not in the app" (paragraph "Arrived since the nine visual fixes") against its own correction at the top ("settings and the world picker ARE native... since 0af01e4"). Row P2.
12. **Ask rule.** CLAUDE.md: "Ask only for what only he can give... one at a time"; DL 73 and T112 #9: collect them in one list and never block work. Row P6.
13. **Asking notifications.** DL 47 (decided: B core, quiet C, asking notifications) and OFE tail ("OFF at install, offered once in context") against REM (6) ("cut for this version"). Row R6.
14. **Hold.** SPEC and D1-22 ("no long-press"), IM rule 3 ("hold exists in exactly two places"), DL 57 (long press on the bot stays as a shortcut). They agree only if rule 3 is adopted as written. Rows H12, M11.
15. **POOL against SC/MC on settings.** POOL says "Settings: look message held, unsent" and "real world picker waits for the settings look"; SC C and MC say settings is native since 77215ee and the picker since 0af01e4. Row P3.
16. **Hands.** T73 #11 ("hands are not cancelled for good"); DL 58 and 60 ("no hands on the bot"). Later record wins. Row B10.

## Things said by him that have no home at all (T100 to T112)

Each of T100 to T112 was traced item by item. Everything not listed here has a home (a file, a decision, or a Mac or lead task).

- **T100 #2** (a different local session under the lead if the Mac one cannot be controlled): the ledger says "kept as the fallback"; no document holds the fallback's steps. Low risk; now relevant because the Mac session shows disconnected since 12-07 (P17).
- **T104 #1** (the lead may open the key form; he enters it from the computer): superseded in practice by DL 70 (key on the Mac). The ledger row still says the form is to be opened again; no record closes it.
- **T106 #3** (systematize, "to be recorded in the decision log when he gives his word") and **T108 #5** (the folder is named `edkOS`): no decision-log section. Row P7.
- **T106 #4** (a developer guide of recurring bugs by symptom, the blur and animation fault as the example): the ledger names "field notes indexed by symptom, device-proven only". `docs/playbook/06_engineering.md` mentions a symptom index; no index file was found. Not in any task list.
- **T106 #6** ("goes into the brain's core page when it exists") and **T106 #8** (a fresh agent as the acceptance test): the vault lives on his Mac and cannot be read from here; no record that the core page exists or that the acceptance test ran.
- **T107 #2 and #5** (the AvenoxBeyin review; "the repository question is to be talked over again"): verdict only in chat; the second is open with no owner. Row P9.
- **T108 #4** (no "Jev" membership; he does not know what Kapı, the global bridge and Yakala are): answered in chat only; no record, and no one is tracking "later, if wanted".
- **T109 #2** (he will paste the install prompt; waits for his word): no record that it was installed. Row P8.
- **T110 #2 and T111 #1, #2** (a small single-purpose app as a side quest in a local session; its questions counted as the brain's test): the count has no home (no counter file), and the app has no repository record. Row P18.
- **T112 #3** (the key study) and **#6** (the collected images) are said to be written; the files `key_cost_speed_2026-12-09.md`, `plain_theme_refs_2026-12-09.md` and the folder `sketches/plain/` are not in the tree. Rows T42, W4, W1.
- **T112 #1** ("every detail asked for and not given up goes into a roadmap"): this inventory is the first half; the roadmap file itself is not written. Row P1.
- **T112 #8** (technical side improved continuously in the background, no endless loop): a standing rule in DL 73; no list says what the background work is. Suggested content: T1, T5, T6, T7, T42, L4.

T101 to T105 items (the plan, the slow turn, the two sessions' protocol, the key, the phone) all have homes: DL 68 to 70, RT, SC, SESSION_MESSAGES, NX.
