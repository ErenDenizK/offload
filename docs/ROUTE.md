# ROUTE: from today's app to a complete version

Written 2026-12-06 by the lead at Eren's request (ledger T101). This file is REWRITTEN, never appended: after
every install and every verdict the lead re-ranks it. It replaces "The one goal now" in `docs/STATE.md` as the
plan; `docs/POOL.md` stays the list of single open items, each of which belongs to one stage here.

## What "complete" means

A person who is not Eren installs the app, starts it without help, speaks, sees the bot hold what was said, comes
back the next day and finds it held, and never needs the developer page. Four sentences, each a gate:

1. **The loop feels right** (speak → the bot places it → it is there). His daily use, on his phone.
2. **The app is whole for him**: everything he needs is reachable without the developer page.
3. **A stranger can start**: first run, permissions, a key, an empty home, things going wrong.
4. **It holds over days**: nothing lost, a thing with a time comes back to him, his data is safe.

After those four: other people (stage 5), then improvement from their evidence (stage 6).

## Where the app is (built / seen on his phone / settled)

| Surface | Built | Seen | Settled | What keeps it from settled |
|---|---|---|---|---|
| Home: things, stacks, days, overview | yes | yes | mostly | taps landing low after a talk (T80 #1, needs his answer) |
| Pop (a thing opened) | yes | yes | no | drops frames on the device; the sentences inside need a copy pass |
| Talk: stage, voice, the agent's tools | yes | yes | no | slow, 4-5 s a turn (T101); the placing tour missing (T97, fixed in code, not installed) |
| Bot: rig, line, light | yes | yes | no | looked low-frame (T97, fixed in code, not installed); presence proposal unanswered; reactions are sketches |
| Motion system | yes | yes | mostly | small rows in the pool |
| Worlds: stone, water; the picker by gestures | yes | on the phone since 0af01e4 | no | he has not reported on the picker; wood unfinished |
| Empty home | two layouts | yes | no | his pick, A or B |
| Settings | yes, in its structure and the app's own controls | on the phone since 0af01e4 | no | he has not judged the native pages; two rows promise what is not built (memory, reminders); no "about" page |
| First run | no (a board exists) | no | no | his verdict on the board; one step is outdated |
| App icon | no (direction chosen) | no | no | refinement, then into the app |
| Things going wrong: no network, no key, mic refused | partly | no | no | never walked through as a user |
| Reminders for things with a time | no | no | no | not designed |
| Release: other people's key, privacy text, test group | no | no | no | needs decisions only he can make (money, accounts) |

Read as layers (`docs/playbook/08_finishing.md`): definition, structure, port and behaviour are done; feel is
two thirds done; completeness is one third done; release is not started.

Every surface and menu, with its gaps and its own route (S1 to S9): `docs/SCREENS.md`.

## The stages

Each stage is one or two batches, each batch one install. A stage ends on what he sees on the phone, not on what
was built. Work inside a stage is ordered; stages 1 and 2 overlap because their owners differ.

### Stage 0 · done in code, on the phone since a976363 (2026-12-06 02:59; the phone now has 752e949), waits for his eye
- T97 #1: the bot drawn at the display's rate; developer switch "Bot 30 Hz" for comparison (delete after his word).
- T97 #2: the tour waits for a new thing's place instead of skipping the visit.
- T101: two Debug timestamps (end of speech, first visible change) for the slow-turn numbers.
- Gate, still open: he opens the app, the bot moves smoothly at rest, and a new thing is carried to its place.

### Stage 1 · the loop feels right
| # | Item | Owner | First step |
|---|---|---|---|
| 1.1 | A turn answers fast (T101) | lead (the agent is the lead's code) | numbers from his phone's log, then one change; see "The slow turn" below |
| 1.2 | The tour holds in all four cases (today, two things, later day, into a stack) | Mac | already coded; his eye after stage 0 |
| 1.3 | The pop keeps its frames | Mac | DONE in code and proven on the phone, on the phone since 48cf747 (2026-12-06 04:07): slow frames 52 and 27 before, 14 and 10 after (of about 800), p95 from 13.8-22.3 ms to 8.3 ms; cause was the second home copy during the motion, fix flattens it before its blur. Waits for his eye that the look is unchanged |
| 1.3b | One 30-40 ms frame at each pop open (the pop's own build) | Mac, Eren's yes for a device run | probe ready (831b688); he said "sonra" to the run, so it waits for his word. Acceptable to leave if the cause has no clean fix |
| 1.4 | Taps landing low after a talk | Mac, Eren | his one answer: is the ring under his finger |
| 1.5 | His failed sentences pass as cases with fake things | lead | DONE for today: live evals on the Mac went from 62 to 70 of 73 on Sonnet (said words must be his, ranges, bare hours, consent on a work, prompt agent-2026-12-06.3; decisions §71, §72; `docs/research/evals_2026-12-06.md`). Verified live, on the phone at the next cable (e28b877). Left: a day taken from another clause, an offer without a draft in one run of three |
| 1.6 | The sentences inside a thing's pop | lead | one copy pass in the header's voice, sent as tokens |
| 1.7 | Integration faults (`docs/research/integration_seams_2026-12-06.md`, decision §69) | kit and core DONE (8 commits, each fault reproduced by a failing test first; core 93 tests, kit 111): no empty save over an unreadable file, lenient reading of an older file, no late answer after an erase, no stuck "thinking", held retries, undo only for its moment, a passed time rolls into today. App side briefed to the Mac session (the app must follow two new cases to compile) | no; his eye later on how a rolled thing reads |
- Gate: for two days of his normal use he reports nothing against speaking, placing, opening and closing.
- Not in this stage: new bot gestures, new worlds, relations.

### Stage 2 · the app is whole for him
| # | Item | Owner | First step |
|---|---|---|---|
| 2.1 | Settings: his eye on the native pages (they exist in the app's own controls); a look pass only if he asks | Eren, then lead | three small decisions with it: hide Bildiklerim, Bildirimler until reminders exist, add Hakkında (`docs/SCREENS.md` C) |
| 2.2 | Settings: whatever his eye and the walk find; the entry confirmed on the stage's resting bar | Mac | after 2.1 |
| 2.3 | The world picker (native since 0af01e4): his report | Eren | his eye |
| 2.4 | The key row outside the developer page; "delete everything" reachable | Mac | with 2.2 |
| 2.5 | Empty home: A or B, the other deleted | Eren, then Mac | his pick (already on the phone) |
| 2.6 | The icon: refinement, then asset catalog | lead, then Mac | one sheet to his phone, after 2.1 is answered |
- Gate: he uses the app for a day with the developer page closed and misses nothing.
- At most two of 2.1, 2.5, 2.6 wait for him at once.

### Stage 3 · a stranger can start
| # | Item | Owner | First step |
|---|---|---|---|
| 3.1 | First run: his verdict on the board, the outdated step redrawn, the "bot wakes" question | lead, Eren | show the board once stage 2's study is answered |
| 3.2 | First run native, with the picker from 2.3 | Mac | after 3.1 |
| 3.3 | Things going wrong, walked as a user: no network (the queue), wrong or missing key, mic or speech refused, a turn that fails, a long silence | lead writes the table, Mac builds | a one-page table: what he sees, what the bot says, what he can do |
| 3.4 | Access basics: Reduce Motion everywhere, text that grows, VoiceOver names on the main controls | Mac | an audit list first |
| 3.5 | Turkish and English both complete | lead | string audit against the tokens |
- Gate: a cold install on a clean phone (his, after "delete everything") reaches a first held thing with no help.

### Stage 4 · it holds over days
| # | Item | Owner | First step |
|---|---|---|---|
| 4.1 | A thing with a time comes back to him: the smallest reminder that fits "no guilt" | lead (thinker), Eren's word | one proposal in text, then his word; this is the promise ("I'm holding it"), so it is in, but its shape is his |
| 4.2 | Days roll over correctly; what was not done is carried without red or blame | lead, Mac | scenario run over seven fake days |
| 4.3 | His data survives: update, reinstall, a full disk; an export he can keep | Mac | tests on the destructive paths first |
| 4.4 | His many-day free test read from the log (numbers and failures, on the Mac) | Mac, lead | when he has used it a week |
- Gate: a week of his use with no thing lost and no moment of "where did it go".
- Cut from this version: long-term memory of what he said weeks ago, widgets, relations between things.

### Stage 5 · other people (needs him: money and accounts)
| # | Item | Why it needs him |
|---|---|---|
| 5.1 | Apple Developer Program | money; without it no one else can install |
| 5.2 | How other people get an AI key: each brings their own, or a small relay with his key and a limit | money and an account; the single biggest release decision |
| 5.3 | Production model: Haiku against Sonnet on the same cases, cost per day of use | the lead measures; he decides |
| 5.4 | Privacy text, what leaves the phone, a feedback channel | the lead drafts; his approval |
| 5.5 | Five first testers and what to ask them | his people |
- These are asked one at a time, and not before stage 3's gate, except 5.1, which has a waiting time and can be
  bought earlier if he wants.

### Stage 6 · after the tests
Improve from evidence. The waiting list, in the order the lead would take it: bot presence and reactions
(round 6), the wood world, relations between things, sound at first run, widgets, alternate icons.

## The slow turn (1.1): what is known and the order of work

Known from the code (`ios/OffloadKit/Sources/OffloadKit/Agent.swift`): the model is Sonnet 5.5, thinking is on at
effort "medium", the answer is not streamed, and one turn can take several requests (a request that calls tools,
then another that speaks). Tools and system prompt are cached. Unknown: how his 4-5 seconds divide between the
wait for silence, the number of requests, and each request's time.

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

## How the route stays adaptable

- After every install: his remarks are archived, each gets a stage and an owner here, and this file is rewritten.
  A remark about the loop always outranks later stages.
- A stage's gate is his use, so a stage can reopen. That is expected, not a failure.
- One install per working day when there is something; never an install to prove activity.
- At most two things wait for his verdict. The next one is shown only when one is answered.
- Every row closes on the phone with a commit ("on the phone since"), never on a simulator result.
- Nothing felt under a finger is changed before the fault is observed on the device.
- New ideas go to stage 6's list unless he says otherwise.

## A date that matters

The app is signed with a free Personal Team: each profile lasts 7 days. The current one ends 2026-12-06 23:55
local; after that the app does not open until a build made after that moment is installed (his data stays, same
container). Until the paid developer programme exists (stage 5.1) this repeats every 7 days: the Mac session
reinstalls on his yes. Next expiry after a reinstall on 12-07: about 12-14.

## What waits for Eren now, in order (one at a time)

1. Stage 0 on his phone: is the bot smooth, does it carry things.
2. Empty home: A or B.
3. Is the ring under his finger when a tap lands low (only if it happens again).
Next to be shown: the settings look (2.1).
