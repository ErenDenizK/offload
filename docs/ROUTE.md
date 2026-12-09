# ROUTE: the roadmap to a finished app

Rewritten 2026-12-09 by the lead after T112 (decision §73). This file is REWRITTEN, never appended. It is the one
plan. The row-level inventory behind it (244 items, each with its source) is `docs/research/open_items_2026-12-09.md`;
every surface is in `docs/SCREENS.md`; single small items live in `docs/POOL.md`.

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

## The blocker today

The Mac session (the only one that builds the app and installs to the phone) has been unreachable since
2026-12-07. The signing profile ended 2026-12-06 23:55, so the app most likely does not open on his phone. Until
that session answers, everything below marked Mac waits as a written brief; the lead's own work (design, kit,
core, records) continues. What is on the phone: 752e949 (unless e28b877 was installed on 12-06 night, unconfirmed).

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
| A7 | The sentences inside a thing's pop: one copy pass | lead | OPEN |

### B · Whole, no placeholders (gate 2)
| # | Item | Owner | State |
|---|---|---|---|
| B1 | Reminders, first version (§74): the plan as pure logic, the per-thing override by speaking | lead (kit) | BUILT (core 98, kit 142 tests); not live |
| B2 | Reminders in the app: scheduling, actions, the permission moment, the Bildirimler page | Mac | BRIEFED (`ios/handoff_reminders_app_side.md`) |
| B3 | Settings: hide Bildiklerim; add Hakkında (version, what leaves the phone, feedback); key row and "delete everything" reachable without the developer page | Mac, texts by the lead | OPEN, to brief |
| B4 | Failure and speech states as one set; W1, W2, W5, W6 done in a5fb820 | Mac | BUILT |
| B5 | Empty home: the clock page (§66); the second layout deleted | Mac | OPEN, to brief |
| B6 | Integration faults, app side: a half-typed draft on leaving, a phone call during talk, day change while open, one tour at a time, a visible "held" mark | Mac | OPEN, to brief |
| B7 | Offline: what he sees while words wait, and when they land | lead designs, Mac builds | OPEN (with A3's "held" mark) |

### C · The plain world "Sade" (§73)
| # | Item | Owner | State |
|---|---|---|---|
| C1 | Study: rounds 1 and 2 rejected by him (pastel accents, a clay-like bot; T113). Round 3 follows his four reference screenshots (T114): pure black or white ground, type-led, dark glass controls, one accent taken from a characterful 3D bot | lead (maker) | round 3 shown to him 2026-12-09 at https://claude.ai/artifact/V55cgwZgp4E7veQYtxtPZe; waits for his eye |
| C2 | References and principles (`docs/research/plain_theme_refs_2026-12-09.md`): Liquid Glass from Apple's pages is solid; the voice-visual references are thin because the network is closed to those sites | lead | DONE as far as the network allows |
| C3 | The lead's review of round 1, a round 2 if needed, then tokens: light and dark sets, the accent rule, contrast table | lead | after C1 |
| C4 | The world in the app: appearance following the phone, system materials on the control layer only, default on a new install; the picker gains it; bot colour and form in Settings › Bot | Mac | after C3 |
| C5 | His eye on the phone | Eren | after C4 |
- Contradiction resolved here: settings stay in the app's own controls in the textured worlds (§65) and use
  near-native grouped lists in Sade. One structure, two skins.

### D · A stranger can start (gate 3)
| # | Item | Owner | State |
|---|---|---|---|
| D1 | (BRIEFED: `docs/handoff/first_run_native.md`) First run, native, from board round 3 with §73's decisions (wakes at his touch; plays again after "delete everything"); steps: asleep, waking, the wordless show, a name for the bot, the world (Sade first), microphone and speech, the first thing, the AI step, the home that grows | lead writes the build brief, Mac builds | OPEN, brief next |
| D2 | The AI step: for now "own key" with a guided page (what a key is, where it comes from, test, "Sonra" loses nothing); becomes "nothing to do" when a relay exists | lead texts, Mac | OPEN, in D1's brief |
| D3 | Access: Reduce Motion, Reduce Transparency, text size, VoiceOver names on the main controls | Mac, audit list first | OPEN |
| D4 | Turkish and English complete; display language against speech language stated in Ses ve dil | lead audit, Mac | OPEN |
| D5 | Permission texts read as a stranger, both languages | lead | OPEN |

### E · Holds over days (gate 4)
| # | Item | Owner | State |
|---|---|---|---|
| E1 | A passed time rolls into today as a fact (§69), wording on the phone | Mac | BUILT |
| E2 | Seven fake days run through the kit: carry-over, deadlines, reminders plan, no red anywhere | lead (kit test) | OPEN, after B1 |
| E3 | Data survives update, reinstall, a full disk; export he can keep; tests on the destructive paths | Mac | OPEN (full disk is silent today) |
| E4 | Time zone: the app follows Istanbul whatever the phone says; decide and fix | lead | OPEN |

### F · Could be shipped (gate 5)
| # | Item | Owner | State |
|---|---|---|---|
| F1 | Whose key (study done): a small relay holding his key, per-tester tokens for the first testers, device attestation and daily caps for a public release; the app's transport switchable between direct and relay behind one protocol; the relay's code and tests | lead builds the transport and the relay code; hosting needs his account | client side BUILT (§76, contract written); the relay's server code next; hosting is his |
| F2 | Cost: about 10 dollars a month for a normal user on Sonnet, 0.6 on Haiku (assumed bursts; a turn after five quiet minutes misses the cache and costs about five times more). Next: one Haiku run on the current prompt decides the model; max_tokens to 4000 | lead, Mac measures | OPEN, next live run |
| F3 | App icon: refinement, then the asset catalog, light, dark and tinted | lead (maker), Mac | OPEN |
| F4 | Launch screen matching the first frame; privacy manifest; Release build; warnings | Mac | partly done (24e32b6, 95954a4) |
| F5 | Privacy text, Hakkında's texts, the store page drafts | lead | OPEN |
| F6 | TestFlight checklist from the audit facts | lead | OPEN |

### G · Kept, after the finished app
Bot presence and gestures (round 6), the wood world, alternate icons, sound at first run, relations between
things, widgets, long-term memory with its page, notifications that ask. None is given up; none is in the finished
version. A thing moves up only on his word.

## Order of work (the lead's next steps, top first)
1. Kit: reminders (running). 2. Plain world: review round 1 (running). 3. The first-run build brief (D1, D2).
4. One brief to the Mac with A6, B3, B5, B6 in install-sized batches. 5. Kit: the switchable transport and the
"held" reaction (A3, F1). 6. Texts: Hakkında, privacy, permissions, pop sentences. 7. Icon round. 8. Seven-day run.
Background, never blocking: A2, F2.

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
| 1 | Open the Offload session on the Mac again (it has been unreachable since 12-07) and put the phone on the cable once | nothing reaches the phone without it; the signing ended 12-06 |
| 2 | Apple Developer Program (the enrolment that answered "contact us") | money and identity; ends the 7-day signing and is required for TestFlight |
| 3 | A host for the relay (one small account, a few dollars a month at most) when the code is ready | an account and a recurring cost |
| 4 | If he wants them used: screenshots of ChatGPT's voice dots and Grok's bot | the network here cannot reach those sites; he offered |
| 5 | His eye, when things reach the phone: the plain world, the first run, a reminder arriving | taste, on the device |
