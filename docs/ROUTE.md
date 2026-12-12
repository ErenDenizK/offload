# ROUTE: the roadmap to a finished app

Rewritten 2026-12-09 by the lead after T112 (decision §73). This file is REWRITTEN, never appended. It is the one
plan. The row-level inventory behind it (244 items, each with its source) is `docs/research/open_items_2026-12-09.md`;
every surface is in `docs/SCREENS.md`; single small items live in `docs/POOL.md`.

## The queue (work it top to bottom; updated at every report)

M = the Mac session (app code, installs). L = the lead and its agents (kit, core, relay, docs, texts).
| # | Work | Who | State | Next action | Done when |
|---|---|---|---|---|---|
| 1 | Reminders in the app (§74) | M | ON THE PHONE since 73dbd8c (2026-12-10 01:01); UI tests 3 of 3 | his eye: a reminder arriving | a thing with a time notifies on his phone |
| 2 | The first run, native (nine steps) | M | ON THE PHONE since eac57cc; UI tests 13 of 13 at 7d27482 (a fault after a kill at the key step fixed, not yet installed) | the picker bar that never appeared at the world step is FIXED (f33cd5d: the home was rebuilt on every step change) with a guard (59ad898), not installed yet; VoiceOver shots need the phone; his eye after a "delete everything" | a cold walk on his phone reaches a first held thing |
| 3 | Home and sheets (batch 2): overview row opens the thing; one empty home; I1, I2, I6 | M | ON THE PHONE since 8b8f1ec (2026-12-10 04:18) | his eye | on the phone with its list |
| 4 | Words that wait shown on the home (§79) | M | ON THE PHONE since 8b8f1ec | his eye, when offline | offline sentence shows the line, lands when online |
| 5 | Interruptions (batch 3) | M | ON THE PHONE (ec24525); the tour wait has no test | his eye | on the phone |
| 6 | One press, one contact (batch 4) | M | ON THE PHONE (db56c0b); presses verified by the diff only | his hand | on the phone |
| 7 | Access and language (batch 5) with the strings work orders (`docs/texts/`) | M | ON THE PHONE (4ffbe9b): batch 5, the strings work orders, Reduce Motion for the pop, tour, strip and stage lines, the strip label at 44 pt | strip cards are one element and the unnamed full-screen element is gone (not installed); left: a VoiceOver walk by ear (needs the phone); contrast DECIDED (§87: the third tone lifted to 4.5, barely visible; M makes it the default); Dynamic Type DECIDED (§88: text follows the system size up to 1.35; the standard size is unchanged; M makes it the default) | on the phone |
| 8 | The bot on Haiku (§80) | L, M | ON THE PHONE since fd75285 (2026-12-10; the phone now holds cdb5a6a, 2026-12-11, not launched); DONE: 73 of 75 live; Haiku is the kit default (§82) | on the phone with the next install; his use decides if it is good enough | he reports nothing against the bot for two days on Haiku |
| 9 | Speed ladder (T122), each step measured on Haiku before the next: (a) the bot reacts at the end of his speech, no model; (b) streaming, the bot moves at the first tool name; (c) fewer output tokens on plain captures (thinking off or minimal, shorter lines); (d) the wait for silence before sending; (e) keeping the cache warm; (f) only if the floor is still above about 1.5 s: other providers or fast-inference hosts, judged by the same eval cases | M measures, L changes the kit | ON THE PHONE since fd75285 (2026-12-10; the phone now holds cdb5a6a, 2026-12-11, not launched); measured on Haiku: (b) streaming buys about 150 ms, stays off; effort low keeps quality (74 of 75) but the request is not faster (1932 ms against 1926), only tails and 14% fewer output tokens; default stays medium | (c) closed: thinking off gives 71 of 75 and a shorter request (1645 ms) but more second rounds (1.62), so the turn is no faster; thinking stays on. (a) ON THE PHONE (331829a): the bot nods the moment his speech ends. (d) measured: the app waits 1800 ms of silence before sending (3000 ms under four words), so from his last word to the placed thing is about 4.5 s; the lever is sending early while still listening and discarding if he goes on: BUILT (581dff8), waiting for the phone to be reachable: on a canned 1.5 s answer the wait after `.finish` falls from 1552 ms to about 430 ms. Second request: quiet end is the kit default (§83): 1.41 to 1.10 requests per turn, turn p50 about 2.2 s; reaches the phone with the next install | he sees the bot react at once and the thing placed in about 1.5 s; numbers from his phone |
| 10 | Remaining bot faults: a day from another clause; an offer without a draft | L writes, M runs live | open | one prompt change at a time, each verified live | the case passes three of three with no new failure kind |
| 11 | Relay: accept the default (reminders off) prompt; map an upstream 401 to 502; name stored with a token made optional | L | DONE (eac9a9e, 26 tests) | deploying is Eren's | relay tests green; README updated |
| 12 | TestFlight checklist from the facts | L | WRITTEN (`docs/handoff/testflight_checklist.md`); Apple-side requirements unverified (network) | verify the Apple rows when the membership exists | every line is checked or has an owner |
| 13 | Data safety tests: update, reinstall, full disk; export | M | DONE in tests: update, erase in flight, unreadable file, a failed save, export holds his things only (2117ed7) | install | tests pass; full disk tells him |
| 14 | The full unit and UI suites on the Mac | M | COUNTED class by class at dac2b40 (quiet machine): 34 UI classes, 28 clean, 8 tests failing in 6 classes: missing-key stage path, picker opening (two classes), passed-time wording (two languages), a memory row check, the Release-only test; causes being read; unit suites not yet reported | the cause of each, then repairs and a re-run of those classes | green, or a list of failures |
| 15 | Icon: dark and tinted variants | L, M | ON THE PHONE since fd75285 (2026-12-10; the phone now holds cdb5a6a, 2026-12-11, not launched); DONE (b9dd406): dark and tinted from the icon sketch's own code, read by the lead; into the catalog with the next install | his eye on the home screen | in the catalog |
| 16 | Bot presence at rest: float, livelier eyes, softer shadow (the proposal's numbers; decided by the lead, §73) | M | ON THE PHONE since fd75285 (2026-12-10; the phone now holds cdb5a6a, 2026-12-11, not launched); BUILT (581dff8) with the proposal's numbers; not installed, the phone is offline to the Mac | install when the phone is back; he judges | on the phone |
| 17 | Thinking state: the bot's thinking gestures (magnifier, thinking cloud, laptop, coffee for a long wait) as what he sees while he waits (T123) | L designs round 6 (entrances and exits), then M builds a prop system | REBUILT for ordinary waits (§95, 3f46a96): cloud from 0.6 s, laptop from 1.2 s opening as it lands, a coffee cup at 6 s, a developer row that plays an 8 s wait; read on strips by the lead. NOT on the phone: the phone holds cdb5a6a, where the laptop came at 5.5 s and he never saw a prop; the magnifier unbuilt. Round 7 drawn (§96, `sketches/bot_reactions/round7.html`): on the stage the props sit in front of the bot; the lead read the frames and chose placement A (straight in front, low); the beside set is kept for the home bot at work. ROUND 7 APPROVED by him (T130, §97); props also at rest on the home | M builds: placement A on the stage, the idle props on the home; strips to the lead; install; his eye on the phone | a wait of more than a second shows a gesture, on the phone |
| 18 | Wood world | L | proof sheet, one end rejected | next round; lowest priority | his pick |
| 19 | Sounds for the first run and world change | M reports what plays today, L decides | DONE: reported and decided (§85): no new sounds in the first run or on a world change | the double haptic on waking the bot (M) | a recorded decision |
| 20 | Things in order as joined blocks (relations) | later (G); L (packages), M (app) | three variants drawn, lead picked a; model and bot side BUILT in the packages behind a flag that is off (§93), nothing live, nothing in the app | not in the finished version; when asked: live evals, then the app from `ios/handoff_relations_app_side.md`; his eye on the variant | a run he said sits joined on the phone |
| 21 | Memory about him ("Bildiklerim", §56): what is kept, how he sees and deletes it, how it reaches the bot | L | ON THE PHONE since fd75285 (2026-12-10; the phone now holds cdb5a6a, 2026-12-11, not launched); BUILT: kit and page (8df4cad), checked live, read on screenshots; on in debug builds, off in release | his use on the phone after the next install | a fact he told the bot shows on the page and can be deleted |
| 22 | A first widget: the deadline horizon | M | BUILT (a2627ad), off by default, simulator only; read by the lead | his yes to a new App ID, then `install_phone_widget.sh`; later the app's own leaf and type | on his home screen |
| 23 | Proposal turns in fewer requests; the no-date gate inside proposals; an add with a day and no said words | L | ON THE PHONE since fd75285 (2026-12-10; the phone now holds cdb5a6a, 2026-12-11, not launched); DONE (§89): proposal turns take one request (measured live: 3.5 to 4.2 s, was 7 s); date gaps closed; `proposeHeld` left off | reaches the phone with the next install | a proposal turn in one request, measured |
| 24 | Notifications that ask (§91): two kinds, by rule, off by default | L kit, then M | ON THE PHONE since fd75285 (2026-12-10; the phone now holds cdb5a6a, 2026-12-11, not launched); BUILT, kit and app (ada0e79), simulator tests 4 of 4, read on screenshots; the switch is off by default | rides with the next install; the phone: lock-screen buttons, is a silent evening ask seen; a test for the full-day kind | an ask answered from the notification changes his day and can be undone |
| 25 | Speed rung (e): a warm prompt cache | L | BUILT behind a flag (§92): caching already happens (the prefix is about 5,300 tokens, minimum 512); a warm-up when the mic opens saves only the first request after a pause of five minutes | one live measurement by M (cold against warmed); on only if the gain is over about 150 ms | first-event time with and without, measured |
| 26 | The turn he can follow (T125): on the phone only the thinking part shows; the stage at the top shows nothing he can read and the bot deals things out too fast | M records and measures, a cheap agent reads the frames, L decides the timings | open: recording asked | phase durations on paper, then slower and separated phases | he says he can follow what the bot did |
| 27 | The deadline card's text in the open and close morph (T128): the line break jumps at the end | M | open: asked | record both ways, then make the break travel with the morph | no jump in a 33 ms strip, and his eye |
| 28 | The bot's closed eyes (T132): squeezed by scaling, they look like a bug | L draws a playing study, then M | study DRAWN and published (`sketches/bot_reactions/eyes.html`): today's squeezed ellipse beside four drawn closed eyes, playing; read by the lead; the maker and the lead lean to 1, the lid | his verdict on the playing page; no native order before it | closed eyes he calls good |
| 29 | Onboarding redone step by step with times (T132): tap hint, a designed name field, confirmation, the first thing by choice buttons onto an empty home, the bot explaining what it does | L writes the script and a playing sketch, then M | script WRITTEN and accepted by the lead (§98, `docs/research/onboarding_script_2026-12-12.md`): twelve beats with times; the playing sketch is being drawn | the lead reads the sketch, then it goes to him as a playing page | he walks through it on the phone and nothing is unclear |
| 30 | Settings (T132): opened from the talk it lies over the talk; content cut at a line when scrolled; controls that do nothing ("Tanılamayı yenile") | M | open: asked | fix the two, audit every control and list what does nothing | every control does what it says |
| 31 | The world on the home (T132): it does not work properly; a blackness from below and lagging plate colours while the world or the level changes | M | open: asked | reproduce, film slowly, fix | a change with no black and no lagging plate, filmed |
Design source for the contrast lift: DONE in the sketch, the tokens and the app (25f8c48; drawn tones byte-identical). Left: two goldens and the motion strips re-captured on the Mac, which needs playwright there (For Eren 10).

Open question, his (T123), no work started: whether the app's distinctive look (textured worlds, the clay bot) helps or limits it for a wide audience, and whether to simplify or add another direction. The lead's view: finish in the present look, show five people, decide from their reaction; the worlds system already lets a new skin be added later without touching the structure.
Blocked on Eren (collected at the end of this file): the developer membership, a Cloudflare account for the relay, a quiet Mac for the full suites, his eye on what reached the phone.

## What "finished" means

A person who is not Eren installs the app, starts it without help, speaks, sees the bot hold what was said, is
told when a timed thing comes, comes back the next day and finds everything held, and never meets a control that
does nothing. Gates, each closed on his phone:
1. The loop feels right (speak, the bot places it, it is there).
2. The app is whole: every control does what it says; nothing is a placeholder.
3. A stranger can start: first run, permissions, a way to use the AI, an empty home, things going wrong.
4. It holds over days: nothing lost, timed things come back, his data is safe.
5. It could be shipped: icon, privacy text, release build, a real answer to "whose key".

## Who decides (§73)

The lead decides everything the records support and tells him after. His only: money, accounts, and what only
his eye on the phone can judge. Those are in "For Eren" at the end and never block other work.

## The native side
The Mac session is back since 2026-12-09 19:18Z and has the whole work order (batch 0 and 1, reminders, the first
run, batches 2 to 5, strings, speed). On the phone since 2026-12-10 04:18: 8b8f1ec (batches 0 to 2, reminders, the first run, the waiting line), running on Haiku, signed with a fresh 7-day profile (ends about 12-16). Next on the Mac: reminders, the first run, batches 2 to 5.

## Workstreams

State: DONE-LIVE (verified by live evals or tests) · BUILT (in code, not on the phone) · DESIGN (being drawn or
decided) · BRIEFED (written for the Mac) · OPEN.

### A · The loop (gate 1)
| # | Item | Owner | State |
|---|---|---|---|
| A1 | The agent places what he says: 70 of 73 fake cases on Sonnet (§71, §72, prompt agent-2026-12-06.3) | lead | DONE-LIVE, head e28b877, not confirmed on the phone |
| A2 | Remaining agent faults: a day taken from another clause; an offer without a draft one run in three; "haftaya salı" asking on most days | lead | OPEN, background |
| A3 | Perceived speed: a reaction at end of speech and a "held" mark with no model; then streaming so the bot moves at the first tool call (study: `docs/research/key_cost_speed_2026-12-09.md`) | lead (kit), Mac (stage) | kit BUILT behind a flag that is off (§76); the Mac must compile the Apple-only part and measure live |
| A4 | Numbers from his phone (speech end to sent to shown) | Mac | waits for his turns and a pull |
| A5 | Bot at display rate, the placing tour, pop frames, taps landing low, one slow frame at pop open | Mac | BUILT, waits for his eye; taps-low only if it recurs |
| A6 | Interaction faults I1 to I11 and the five rules (`docs/research/interaction_map_2026-12-06.md`); a tap on an overview row opens the thing (§73) | Mac | OPEN, to brief |
| A7 | The sentences inside a thing's pop: one copy pass | lead, Mac applies | WRITTEN (`docs/texts/pop_sentences_2026-12-09.md`) |

### B · Whole, no placeholders (gate 2)
| # | Item | Owner | State |
|---|---|---|---|
| B1 | Reminders, first version (§74): the plan as pure logic, the per-thing override by speaking | lead (kit) | BUILT (core 98, kit 142 tests); not live |
| B2 | Reminders in the app: scheduling, actions, the permission moment, the Bildirimler page | Mac | BRIEFED (`ios/handoff_reminders_app_side.md`) |
| B3 | Settings: hide Bildiklerim; add Hakkında (version, what leaves the phone, feedback); key row and "delete everything" reachable without the developer page | Mac, texts by the lead | ON THE PHONE since 9c880e2, waits for his eye |
| B4 | Failure and speech states as one set; W1, W2, W5, W6 done in a5fb820 | Mac | ON THE PHONE since 8dc2e5c |
| B5 | Empty home: the clock page (§66); the second layout deleted | Mac | OPEN, to brief |
| B6 | Integration faults, app side: a half-typed draft on leaving, a phone call during talk, day change while open, one tour at a time, a visible "held" mark | Mac | OPEN, to brief |
| B7 | Offline: what he sees while words wait, and when they land | lead designs, Mac builds | OPEN (with A3's "held" mark) |

### C · (removed) The plain world
Cut on 2026-12-09 (§77) after three rejected rounds. The app stays dark with its worlds. No work here.

### D · A stranger can start (gate 3)
| # | Item | Owner | State |
|---|---|---|---|
| D1 | (BRIEFED: `docs/handoff/first_run_native.md`) First run, native, from board round 3 with §73's decisions (wakes at his touch; plays again after "delete everything"); steps: asleep, waking, the wordless show, a name for the bot, the world (stone first), microphone and speech, the first thing, the AI step, the home that grows | lead writes the build brief, Mac builds | OPEN, brief next |
| D2 | The AI step: for now "own key" with a guided page (what a key is, where it comes from, test, "Sonra" loses nothing); becomes "nothing to do" when a relay exists | lead texts, Mac | OPEN, in D1's brief |
| D3 | Access: Reduce Motion, Reduce Transparency, text size, VoiceOver names on the main controls | Mac, audit list first | OPEN |
| D4 | Turkish and English complete; voice and truth breaks in the strings | lead audit, Mac applies | AUDITED (`docs/texts/strings_audit_2026-12-09.md`): 14 English fixes, 10 voice breaks, 7 lines that say what the code does not do |
| D5 | Permission texts read as a stranger, both languages | lead | OPEN |

### E · Holds over days (gate 4)
| # | Item | Owner | State |
|---|---|---|---|
| E1 | A passed time rolls into today as a fact (§69), wording on the phone | Mac | BUILT |
| E2 | Seven fake days run through the kit: carry-over, deadlines, reminders plan, no blame word | lead (kit test) | DONE as a kit test (§78); two faults found and fixed |
| E3 | Data survives update, reinstall, a full disk; export he can keep; tests on the destructive paths | Mac | OPEN (full disk is silent today) |
| E4 | Time zone: the app follows the device (§78) | lead; one line in the app | kit BUILT; the app passes the zone in |

### F · Could be shipped (gate 5)
| # | Item | Owner | State |
|---|---|---|---|
| F1 | Whose key (study done): a small relay holding his key, per-tester tokens for the first testers, device attestation and daily caps for a public release; the app's transport switchable between direct and relay behind one protocol; the relay's code and tests | lead builds the transport and the relay code; hosting needs his account | client side and the relay's server BUILT (`relay/`, 23 tests, never run in Cloudflare); deploying is his, steps in `relay/README.md` |
| F2 | Cost: about 10 dollars a month for a normal user on Sonnet, 0.6 on Haiku (assumed bursts; a turn after five quiet minutes misses the cache and costs about five times more). Next: one Haiku run on the current prompt decides the model; max_tokens to 4000 | lead, Mac measures | OPEN, next live run |
| F3 | App icon: in the app (the chosen direction); dark and tinted variants later | lead, Mac | DONE for the default icon |
| F4 | Launch screen matching the first frame; privacy manifest; Release build; warnings | Mac | partly done (24e32b6, 95954a4) |
| F5 | Privacy text, Hakkında's texts, the store page drafts | lead | DRAFTED (`docs/texts/privacy_and_store_2026-12-09.md`); retention facts unverified |
| F6 | TestFlight checklist from the audit facts | lead | OPEN |

### G · Kept, after the finished app
Bot presence and gestures (round 6), the wood world, alternate icons, sound at first run, relations between
things, widgets, long-term memory with its page, notifications that ask. None is given up; none is in the finished
version. A thing moves up only on his word.

## Order of work (the lead's next steps, top first)
1. Kit: reminders (running). 3. The first-run build brief (D1, D2).
4. One brief to the Mac with A6, B3, B5, B6 in install-sized batches. 5. Kit: the switchable transport and the
"held" reaction (A3, F1). 6. Texts: Hakkında, privacy, permissions, pop sentences. 7. Icon round. 8. Seven-day run.
Background, never blocking: A2, F2.

## The slow turn (1.1): what is known and the order of work

Measured 2026-12-10 on Haiku (the shipping model), streamed, 75 fake cases: first event after about 1.0 s,
first tool name after about 1.8 s, the request done after about 1.9 s (p95 4.0 s); a turn about 2.7 s at 1.4
requests. So streaming by itself gives the bot only about 150 ms of head start; the second of waiting before the
first event and the 0.8 s before the tool name are the time to attack. Effort low did not shorten it (three runs: 1785 ms
to the first tool name, thinking still in about 95% of turns), so thinking was turned off as a measurement: the request fell to 1645 ms but 62% of turns needed a
second request and four cases failed, so the turn was no faster. Thinking stays on. What is left to attack is the
second request (four turns in ten) and what needs no model. What needs no
model (the bot reacting at the end of his speech) remains the largest change in what he feels.

Measured 2026-12-06 on the Mac (live evals, 73 fake cases, three runs each; not his phone yet):
| | Sonnet 5.5 (production) | Haiku 5.5 |
|---|---|---|
| Cases passed | 62 of 73 | 60 of 73 |
| Requests per turn | 1.25 (max 4) | 1.44 (max 5) |
| One request, median | 2.6 s (worst 6.0) | 1.9 s (worst 5.6) |
| A turn, median / p95 | 2.8 s / 6.7 s | 2.5 s / 6.6 s |
| Cost of the run | 1.09 dollars | 0.09 dollars |
What it says: a turn is mostly one request of about 2.6 seconds, so "two requests" is not the cause. Haiku is a
quarter faster per request, takes more requests, and ends at the same turn time: it is the cost lever (twelve
times cheaper), not the speed lever. His 4 to 5 seconds are therefore about 2.8 of model plus what comes before
the request (the wait for silence) and after it; the phone's own numbers will divide that. The same run at
effort "low" gave equal quality and equal time, so effort is not the lever either: one request of about 2.6 s is
the floor, and the work is what he perceives (the bot's first reaction, the wait before the request, streaming).
What the failing cases showed, with the order of fixes: `docs/research/evals_2026-12-06.md`.

Order (the rule from 2026-12-05: one observation, then one change):
1. Numbers from his phone's log (aggregates only). None yet: the log ring was filled by another probe's events and held no turns; fixed in 2f45eb8 (on the phone since 2026-12-06 14:34), so the numbers come from his next turns and a pull.
2. Depending on where the time is:
   - most turns take two requests → let the model act and speak in one message, so a plain "add this" is one request;
   - a single request is slow → lower effort for plain turns, keeping it for unclear ones; verify on the eval cases;
   - the wait before the request is long → shorten the silence threshold or send on the final transcript;
   - none of these is enough → stream, so the bot starts moving on the first tool call instead of the last byte.
3. Haiku on the same cases is the larger lever and belongs to 5.3; it is measured now, decided later.
- Target: the bot visibly reacts within one second of the end of speech, and the thing is placed within about
  two and a half. The first reaction is what he feels; it does not need the model.
- Before any change to request parameters the lead reads the current API documentation (model ids, effort,
  streaming); nothing from memory.

Then and now, on paper (T124). What he last used: Sonnet, one whole turn p50 2.6 to 2.8 s (p95 6.7 s), sent only
after 1.8 s of silence, nothing shown until the answer: about 4.5 s from his last word to the placed thing. Now, in
code and waiting for an install: Haiku with the quiet end, turn p50 2.2 s (p95 5.3 s) measured live on 75 cases;
the request leaves 0.7 s after his last word, so on the simulator with a canned 1.5 s answer the thing is placed
0.43 s after the silence window ends (1.55 s without); the bot nods the moment the window ends. Expected from his
last word: about 2.9 s to placed, of which 1.8 s is the window that keeps him from being cut off. Cost per turn is
about a twelfth. Not measured: any of this on his phone and network; turns that need a proposal still take two
or three requests (6 to 9 s); since §89 they take one request, 3.5 to 4.2 s measured live.

## How the route stays adaptable

- After every install his remarks are archived, each gets a row here, and this file is rewritten. A remark about
  the loop outranks everything else.
- A gate is his use, so a workstream can reopen. That is expected.
- An install carries a numbered list of what he will see; never an install to prove activity.
- At most two things are SHOWN to him for a verdict at a time; building does not wait for verdicts.
- Nothing felt under a finger is changed before the fault is observed on the device.
- A branch of background work that stops improving is recorded and left.

## For Eren (collected; none of it blocks the work above)

| # | What | Why only he can |
|---|---|---|
| 2 | Apple Developer Program (the enrolment that answered "contact us") | money and identity; ends the 7-day signing and is required for TestFlight |
| 3 | A host for the relay (one small account, a few dollars a month at most) when the code is ready LATER by his word (T127): first an app that works among people he knows, and the Apple membership | an account and a recurring cost |
| 5 | His eye, when things reach the phone: the first run, a reminder arriving | taste, on the device |
| 6 | A time when the Mac is quiet, for the full unit and UI suites | they need the machine under low load |
| 7 | DONE 2026-12-10 (installed fd75285; only the VoiceOver walk still needs his word). Was: the phone reachable by the Mac: ten finished pieces wait for one install (early sending, rest life, the picker fix, the save line, name and talk level, export, strip cards) | only he holds the phone |
| 9 | DONE 2026-12-11: his yes given (T127); the Mac registers the one App ID and installs the widget | his account |
| 10 | DONE 2026-12-11: his yes given (T127) for the `playwright` node package on the Mac, for goldens and motion strips only | installs are his to allow |
| 11 | The warm-cache measurement (rung e): the Mac session may no longer read the API key, so two commands wait for him to start in his own shell on the Mac (they are in `ios/handoff_streaming_app_side.md`, "Rung e"; under a cent, about an hour); the live check of relations (cases o01 to o08 with `--relations`, a few cents) waits the same way. Not urgent: the flag stays off until then | the key is his |
| 8 | CLOSED 2026-12-11: he has no opinion; the usual level stays | taste; he reads it on the phone |
