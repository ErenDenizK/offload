# 04 · Product definition

Evidence: Offload, 2026-11-28 to 12-04, 563 commits, one owner (Eren), a cloud lead, a native builder. References: `DL §n` = `docs/decision_log.md`; `Dn`/`Tn` = dictated/typed message in `docs/eren/LEDGER.md`.

## 1. Promise, feelings, the "never" list

**Done.** Before any screen, the planning conversation was compressed into `docs/design_brief.md`: one promise ("Say it, forget it, I'm holding it"), one core emotion (relief), an arc (tension → release → order → relief), a "we are / we are not" pair, and a never list (no red overdue, no streaks, no praise, no confetti, no exclamation marks). The method: a "why?" chain on the owner's own examples (shower, stickers), each ending in a rule ("Unloading is the user's job, organizing is the app's. Never ask for both at the same moment").

**Bought.** A judge that every later document cites in its first paragraph: the assistant contract, the character research, the header study, the AI question chains ("after he spoke, did he have to think about it again?"). Cases it settled without asking him: no "behind plan" display on works (DL §35), a passed deadline stated plainly without red, notifications that only ask and never count misses (DL §47), mood used but never named back to him (DL §56), an unnamed bot that never complains.

**Cost.** The promise judges copy and behaviour well and layout badly: home structures failed twice on day one (DL §15–§16) with the brief in hand. The brief's concrete parts (tab bar, Liquid Glass, one theme) were all dropped; the feelings survived.

**Rule.** Day one: promise in one sentence, one core emotion, a never list, all in the owner's words with the why-chain kept. Mark everything concrete as "direction, not spec". Open every brief and research note with "judged against: <promise>".

## 2. The user

**Done.** "Personal first" (DL §1), restated as "for Eren and people he knows first" (DL §55). The user is described as a feeling (arrives tense, leaves lighter), not a persona.

**Bought.** Whole problem classes vanished: no backend, no billing, each person's own API key in the Keychain (DL §50), persistence as one JSON file (DL §45), Turkish first, the expensive model while testing (DL §53), full request logs kept on his phone.

**Cost.** One person is the only tester and the only judge; the independent evaluation's top risks were "everything waits on one person" and "on the phone is read as tested" (`docs/EVALUATION.md`). Postponed: widgets, TestFlight, price comparison, a key proxy, any second user. Settings, onboarding and the empty home were first asked for on day 3 (T74, "a menu fit for a user") and became the long tail.

**Rule.** Name the first user explicitly and list what that choice removes. In the same sitting list what a second user needs (first run, empty state, settings) and skeleton those surfaces in week one, even if built last.

## 3. The core loop and its protection

**Done.** One job (DL §1): speak → the app shows a clear picture → it holds it. Four tools. (a) Synthesis: ask "which primitive does this idea melt into?", not "does it get in?". (b) A parked list (DL §12) and a rejected list (DL §13) from day one. (c) `docs/POOL.md`: every open wish with source id, owner and status; a ledger table per message, each row ending in "where it went". (d) "Held" as a recorded state.

**Bought.** Ideas landed without growing the product: sequences became one model field (`after`) and a corner rule (DL §57); an imaginer's 55 ideas produced two rulings and one rejection (DL §56) (his view: "the list itself does no real work; my reactions to it may", D64#19).

**Cost.** The pool rotted when not maintained: it stopped at D61 while messages reached T67; a check found 24 of 35 visual items unbuilt and 5 without an owner, and the owner asked "are my feedbacks wasted?" (T67, T69).

**Rule.** One pool, one row per wish, updated the same day; a cheap agent audits it against git after every few messages. Never tell him "noted" without a file path.

## 4. Product logic

**Done.** After three sketch rounds the lead stopped drawing and wrote `docs/product_logic.md`: 62 situations, each answered by one of nine principles, unknowns marked "?". Hard questions went through the thinker loop: three independent proposals → the lead merges → a critic attacks → draft 2 (`docs/spread_work_model.md`, `docs/research/spread_work/`). The resulting model: one kind of thing; shape (fixed-time entries, never ticked) versus load; a thing may have a measure, and only then is it spread work shown as today's share; one grouping primitive (the stack); three endings only (done, not today, drop).

**Bought.** UI and AI decisions became lookups. The agent's tool set is the model's verbs (add, edit, move, close, close_work, drop, restore, not_today). The pure core (reducer, validator, undo, dates; 41 tests) was written before any UI and survived the AI rebuild unchanged (DL §54).

**Cost.** Two of nine principles (a separate "whenever" home, a row of action buttons) were overturned by the owner the same night. Text does not predict his eye; the other seven stood.

**Rule.** After the first two or three sketch rounds, write the scenario audit and compress it into fewer than ten principles. Use proposals plus a critic only for the one or two hard objects.

## 5. Product = agent + interface

**Done.** "The AI is the hand that operates the UI" (DL §1); the bot is the agent's body and its movement is the AI's cursor: it flies to what it changes, and visible changes happen after the talk, when the bot goes to work (DL §56). The architecture went through three shapes in two days: one structured-output call → a fast path plus an assistant path (DL §47) → one agent with tools (DL §54). The last came from the owner's doubt, confirmed by a review briefed without the lead's opinion. The line that held: the model decides intent, wording and which tool; code guarantees dates, ids, idempotency, undo, and when a change is large enough to need a yes. Guarantees live inside the tools; a failed check returns to the model with the reason. Then "expectations before rules" (DL §55): 90 scenarios in 29 families, 81 mechanically gradable, 23 marked EREN DECIDES, on a page that stores his choices.

**Bought.** An end to prompt patches quoting his last complaint.

**Cost.** A rebuild on day 3 that queued his visual fixes behind it for hours. At the last evaluation the scenarios had not been run live and his 23 choices were unrecorded; agent quality rested on two live turns.

**Rule.** With AI: write the scenario book before the first prompt, get his marks, run it. Without AI the same holds for any behaviour the app performs on its own (sorting, defaults, notifications, empty states): write "situation → end state → what he sees" cases, have him mark the taste ones, and give every automatic change a visible cause.

## 6. Research

**Changed a decision:** the architecture review (→ one agent, DL §54); the capture test on fake utterances (Haiku 21/24, kept the cheap model as the target); the sea-floor light research (→ the background, DL §34–§36); the character note (one character, no presets, DL §52); the task-app mechanisms (due versus planned day, an honest "drop" ending).
**Did not:** the speech vendor comparison (recommended a cloud hybrid; Apple's on-device Turkish worked in the first live test, D49); the iOS 26 glass note (glass was never used); the header-voice proposal (still unjudged); onboarding research (two recommendations overruled by him).

**Rule.** Research when the answer is a fact or a mechanism and a wrong guess costs a rebuild. Ask the owner when it is taste. A device test beats a vendor comparison. Every note opens with what it could not verify.

## 7. Reversals and drift

Examples: Liquid Glass decided, never used. "One theme, perfected" became three materials with a fullness control (DL §57). The world picker was redefined four times in one day (DL §62 → §63 → §65 → §66 → §67). Bot hands: removed, reopened, closed (DL §40, §57, §58). The bot growing on the stage: "fine" (T83), built, rejected (T85). "Show him at most three options" (DL §37) became "hide nothing, sort into tiers" (DL §39) the same day.

**Absorbed by:** a "Superseded" line on the old decision; a correction rule ("when he corrects a detail, change that detail only; restate an ambiguous sentence in one line before building on it", `docs/eren/EYE.md`).

**Cost.** About five million sub-agent tokens in a day and a half, nine review pages open at once, rounds launched on superseded feedback (`docs/work_system.md`, T84).

**Rule.** Treat a spoken "fine" as provisional until he has used the thing. Build reversible first (a developer switch). Never start round n+1 before a verdict on round n.

## 8. Finishing

"Complete" was defined as three things (`docs/STATE.md`): the agent works on the phone, motion matches the frozen prototype and his visual items, the user flow exists. **Estimate, not a measurement:** about two thirds done. Built and installed: home, pops, works, stacks, stage, tour, light, two worlds and their picker, one tool-using agent, sound, settings in skeleton form. The remaining third is almost all owner-gated or feel: onboarding (a greybox board awaiting his verdict, nothing native), the settings look, the third world, bot props and rest presence, ordered things (designed, unruled), memory and notifications (unbuilt), the scenario run and the cheaper model, icon refinement, mark calibration, one unreproduced tap bug.

**What kept it long:** studies finished faster than he could review them (two links had to be sent twice, T83); "installed" was reported where "tried" was meant; polish items sat behind architecture work; feel items have no numeric exit.

**Rule for the next project.** (1) Skeleton the whole flow, including first run, empty state and settings, before any look. (2) At most two studies awaiting him. (3) Each item carries three states: built, on his device, confirmed by him. (4) His reports from the device outrank every study. (5) Put developer switches and strength controls in the app so feel is tuned in his hand. (6) Write the definition of "complete" on day one and count against it weekly.

## Method → verdict

| Method | Verdict | Evidence |
|---|---|---|
| One-sentence promise + never list from his words | ACCELERATED | Judge cited in every later brief |
| User defined as a feeling, owner first | USEFUL | No backend or billing; one tester |
| Postponing second-user surfaces | PAINFUL BUT NEEDED | Became the unfinished third |
| Synthesis into primitives | ACCELERATED | Sequences = one field; grouping = one stack |
| Pool + ledger verdict tables | PAINFUL BUT NEEDED | Stale pool caused T67/T69 |
| Scenario audit → nine principles | USEFUL | Seven of nine stood |
| Thinker loop (proposals, merge, critic) | USEFUL | Spread-work model |
| Pure core before UI | ACCELERATED | Survived the agent rebuild untouched |
| Model decides, tools guarantee | ACCELERATED | Replaced two failed wirings (DL §54) |
| Independent review without the lead's view | ACCELERATED | Reversed the architecture in one pass |
| Scenario book marked by the owner | USEFUL | Stopped prompt patching; not run live |
| Unbounded imaginer | NEUTRAL | Value was his reactions (D64#19) |
| Vendor and platform research before a device | WASTE | Speech and glass notes changed nothing |
| Small test on fake data | USEFUL | 21/24 fixed the model choice early |
| "Superseded" marks on old decisions | USEFUL | A missed one was flagged by the evaluation |
| Building on a spoken "fine" | WASTE | Stage-bot growth built, then removed |
