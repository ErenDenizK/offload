# SCREENS: every surface and menu of the complete version, and the route for each

Written 2026-12-06 by the lead at Eren's request (ledger T104). Companion to `docs/ROUTE.md`: that file orders the
work by gate; this file is the inventory, so no surface or nuance is missed. Rewritten, never appended.
States: **native** (in the app) · **native, plain** (in the app in its structure, look not judged) · **board**
(a browser study) · **none**. "His word" means a verdict only he can give.

Facts marked (to confirm) were read from code and names, not seen running; the Mac session's walk with
screenshots (`ios/reports/walk_2026-12-06/`, in progress) confirms or corrects them.

## A · The home family

| Surface | State | Decided | Missing or open | Needs him |
|---|---|---|---|---|
| Home: header sentence, day line, things, stacks | native, on the phone | the frozen skeleton | taps landing low after a talk (T80 #1) | his answer if it recurs |
| A stack open; the work view | native | skeleton | nothing known | no |
| Overview | native | skeleton | nothing known | no |
| The past (earlier days, heard rows) | native | D70 | the stage past's rows wear the wrong ring (small) | no |
| Day bar and strip | native | skeleton | nothing known | no |
| Pop (a thing opened) | native | skeleton | frames fixed (48cf747); one slow frame at open (1.3b); the sentences inside need a copy pass | his eye on the look after the fix |
| Empty home | native, two layouts (A, B) | §66: a clock page, bot in its corner | one is chosen, the other deleted; how it grows at 1, 3, 8 things was sketched, not judged | A or B |
| Things in order (joined blocks) | board, three variants | §57 | cut from this version | later |

## B · The talk family

| Surface | State | Decided | Missing or open | Needs him |
|---|---|---|---|---|
| Stage: listening | native | §64, §67 (the light follows the voice) | his check of the voice light | his eye |
| Stage: thinking | native | | the wait feels long: 4-5 s (T101) | no; numbers first |
| Stage: wait phase with its bar (settings left; keyboard and mic right) | native (to confirm that the settings entry is on the bar) | §60, §64 | | no |
| Stage: typed input | native | | | no |
| The agent's questions: a choice, an offer, a proposal to confirm | native (strings `choice`, `offer`, `proposal`, `ask`) | §54 | never walked case by case as a user; the 23 scenario items marked for his decision | later, in one sitting |
| The placing tour | native, fixed in a976363 | T97 | his eye | his eye |
| When a turn fails: no key, offline, key rejected, timeout, busy, spend limit, refusal, unclear, bad request | native lines (`failure.*`) | no guilt, one line | never seen together; what he can DO after each (retry, open the key page, nothing) is not designed as a set | no, unless a line reads wrong to him |
| When speech fails: mic refused, recognition refused, Turkish unsupported, model downloading, unavailable | native lines (`speech.*`) | §63: two choices, try again or skip | the path into iOS Settings when a permission was refused earlier | no |
| Offline: what he said is kept and sent later | native in the kit (`OfflineQueue`) | | what he SEES while something waits, and when it lands | maybe one look |
| The bot's own gestures (coffee, laptop, magnifier, thinking) | board, round 5 | §58 | round 6; when each plays | later (stage 6) |
| The bot at rest: presence (float, livelier eyes, shadow) | proposal in numbers | T71 | his word on the proposal | yes, one look |

## C · Settings and its pages (native, plain, in the app's own controls; structure approved §60, §65)

| Page | What is there | Missing or open | Needs him |
|---|---|---|---|
| Root list | Ortam, Bot, Bildiklerim, Bildirimler, Ses ve dil, Verin, (Geliştirici in Debug) | the look was never judged by him on the phone; his idea of mixed shapes (squares, half rows, thin rows) is untried | his eye on the native pages first; a look pass only if he asks |
| Ortam | opens the world picker | see D | see D |
| Bot | name, how much it talks, the key row | | no |
| Key page | field, save, test, remove | the "what is a key, where do I get one" help for a stranger; depends on the release decision (own key or relay) | stage 5 |
| Bildiklerim | an empty page ("nothing yet") | long-term memory is cut from this version, so the page promises something that does not exist. Lead's proposal: hide the row until memory exists | one yes or no |
| Bildirimler | a switch and two examples | nothing is behind the switch: no reminder is ever sent. Either reminders are built (ROUTE stage 4) or the row is hidden until then; it must not ship as a dead switch | the shape of a reminder |
| Ses ve dil | language of speech, sounds, haptics | the app's display language against the phone's language is not stated anywhere | no |
| Verin | export, "delete everything" as a sentence with a hold | export format and where it goes; tests on the destructive path | no |
| Hakkında (new, proposed) | none | version and build stamp, what leaves the phone and to whom (speech to Apple or on the device, text to Anthropic), a way to send feedback, the privacy text. Needed before any outside tester | his approval of the texts |
| Geliştirici | Debug only | must be absent in Release (audit running) | no |
| Entry | the stage's resting bar; a long press on the bot as a quiet shortcut (to confirm both) | a stranger can only find settings after a first talk; whether that is enough is a first-run question | with the first run |

## D · The world picker (native; §65, §66, §67)

| Part | State | Open | Needs him |
|---|---|---|---|
| Sideways drag changes the world, vertical drag the fullness, step button, dots, "Tamam" | native, on the phone since 0af01e4 | he has not reported on it | his eye |
| Worlds: stone, water | native | mark calibration per world (three mark pairs too close in one stop) | taste, later |
| World: wood | proof sheet | the third stop | his pick on the sheet |
| The nudge that teaches the swipe; "Tamam" only after one swipe in the first run | (to confirm) | | no |

## E · The first run (board round 3, published 2026-12-06 at https://claude.ai/artifact/DhSB9WXCjKKtNc69t8SLsK, unjudged; nothing native)

| Step | Decided | Open | Needs him |
|---|---|---|---|
| 1 Asleep, 2 Waking | §63 | does the bot wake at his touch or by itself | this one question |
| 3 The wordless show (said, taken, carried, placed) | T86 | | verdict on the board |
| 4 A name for the bot | §63: the bot gets the name; the user's is not asked; a blank, no suggestion | naming later in Settings › Bot (exists) | verdict |
| 5 The world | §65 to §67 | redrawn in round 3 (three frames: opens with a nudge, sideways, vertical or the step button) | verdict |
| 6 Microphone, then speech recognition | §63: refusal has two choices | recognition is a second, separate permission; Turkish model may need a download | verdict |
| 7 The first thing | | | verdict |
| 8 The key, right after the first sentence, "Sonra" loses nothing | board | depends on the release decision (own key or relay): with a relay this step disappears | stage 5 |
| 9 The empty home that grows | §66 | ties to A/B | with A/B |
| After "delete everything": does the first run play again | none decided | lead's proposal: yes, from step 1 | one yes or no |

## F · Outside the app's own screens

| Surface | State | Missing or open | Needs him |
|---|---|---|---|
| App icon | direction chosen (§60); the asset catalog has an icon set (content to confirm) | refinement (glance, taller eyes, a small in-plane tilt); default, dark, tinted; alternates per world later. An icon is required to upload a build | one sheet |
| Launch screen | (to confirm) | must match the first frame of the app so the start does not flash | no |
| Permission dialogs' texts (microphone, speech recognition, notifications later) | strings exist (`InfoPlist.xcstrings`) | wording read as a stranger, in both languages | no |
| A reminder (notification) | none | its text, its time, what a tap opens; no guilt, no "overdue" | its shape (stage 4) |
| The share sheet for export | system | | no |
| Widgets | none | cut from this version | later |
| The store or TestFlight page: name, subtitle, description, screenshots, what to test | none | needs the developer membership first | stage 5 |

## G · Menus and gestures (the interaction map)

A map of every touch the app answers today was extracted from the code
(`docs/research/interaction_map_2026-12-06.md`, with the lead's five rules and eleven plain faults): each element, its gesture, what it does, and three
lists: inconsistencies, things that look tappable and are not or act without a visible sign, and gestures that
compete. From it the lead writes the rules (what a tap means, what a hold means, everywhere) and the fixes.

## The route for the screens

Ordered so that each step unblocks the next and so that at most two things wait for him at a time.

| # | Step | Owner | Needs him |
|---|---|---|---|
| S1 | Know what exists: the walk with screenshots, the interaction map, the integration audit | Mac, agents, lead | no |
| S2 | Fix what is plainly wrong in existing screens (faults, dead controls, lines that read wrong, language gaps), smallest fixes, listed | lead for kit and strings, Mac for the app | no |
| S3 | First-run board round 3 to his phone | lead | verdict + the waking question |
| S4 | Settings: his eye on the native pages; three small decisions together (hide Bildiklerim; Bildirimler until reminders exist; add Hakkında) | lead asks, Mac builds | yes, short |
| S5 | Failure and speech states designed as one set (what he sees, what he can do), then built | lead, then Mac | only if a line reads wrong |
| S6 | Empty home A or B; the icon sheet | Eren; lead | two picks |
| S7 | First run native, from the judged board, using the picker and the states from S5 | Mac | his eye on the phone |
| S8 | Reminders: proposal, his word, build; then the Bildirimler page is real | lead, Mac | the shape |
| S9 | Release decisions and what they change: the key step and key page, Hakkında's texts, the store page | lead drafts | money and accounts |

S1 and S2 need nothing from him and run now. S3 and S4 are the next two things he is shown.
