# AI questions: root causes before building

Asked for in dictation 61 (#7, #8): an agent that keeps asking what can go wrong, what we try to
measure and what data is useful, until each question bottoms out. Written 2026-11-30 against the
code in the working tree (the one-agent rebuild of §54 is half done: `Agent.swift` exists but is not
committed), the review (`docs/research/ai_architecture_review.md`), dictations 49, 51, 59, 60, 61 and
the ledger. The review and §54 were treated as claims, not as settled.

Each chain: **question → what we know (evidence) → root**, where the root is one of
FACT, MEASURE THIS (how), EREN DECIDES, BUILD THIS.

---

## 0. What the product asks of the AI, in one line

The promise is "say it, forget it". So the AI's job is measured by one thing: **after he spoke, did
he have to think about it again?** Every question below comes back to this. A miss is worse than an
extra question; an extra question is worse than a correct silent action; a wrong action he cannot
see is the worst of all, because it breaks "forget it" for every later utterance.

## 1. Understanding

1. **Misheard dictation.** Does the agent know its input is speech-to-text? → The prompt files are
   being rewritten; the old fast prompt had no such notice, and the model got only the final string.
   D59: a misheard sentence produced "Duş" and "Duş al" on tomorrow. Apple's speech stack may expose
   alternatives or confidence per segment; we do not pass them. → **BUILD THIS:** tell the agent the
   words are dictated and may be misheard; pass low-confidence spans or alternatives if the engine
   gives them. **MEASURE THIS:** in the developer log, mark turns where he re-spoke the same intent
   within 60 s; read 30 of them to see how many began with an ASR error rather than a model error.
2. **Why did the misheard sentence become two things instead of one question?** → Because adding is
   free and asking costs. The duplicate check is lexical (`Similar.score` in `Conversation.swift`):
   "Duş" vs "Duş al" scores, but "spor" vs "gym'e git" or "annemi ara" vs "anneme dön" will not. →
   **FACT:** semantic duplicates are guarded only by the model reading the view. **MEASURE THIS:** a
   synthetic case set of 20 paraphrase pairs (fake things) on both models.
3. **Turkish and English mixed.** "meeting'i perşembeye al", "deadline'ı cuma", and ASR spelling
   English words the Turkish way ("mitingi", "dedlayn"). → The date table is mixed (`TableDateResolver(.mixed)`),
   titles are not. → **MEASURE THIS:** 15 mixed cases with suffixed English words, both models.
4. **References: "onu", "şunu", "az önceki".** What does "onu" point to? → The conversation ends after
   10 silent minutes, 16 turns, or at midnight (`Conversation.isStale`). The agent does not know which
   thing's pop is open on his screen. → **BUILD THIS:** send the focused thing (open pop, the row just
   placed, the draft on screen) with every turn; it is the most likely referent of "onu". **FACT:**
   "onu" said 11 minutes later has no referent; the agent must ask, not guess.
5. **Midnight.** At 00:30 he says "yarın". The header already treats 00:00–04:00 as "still tonight,
   tomorrow is the day after sleep" (`DayView.headerDay`); the date resolver and the conversation's
   midnight reset use the calendar day. → **FACT:** the header and the agent disagree for four hours
   every night, exactly when an ADHD brain unloads. **BUILD THIS:** one day boundary (04:00) for the
   resolver, the agent's "now" line and the conversation reset; a case for "yarın" at 00:30.
6. **Corrections mid-sentence.** "Yarın, yok yok cumartesi", "Ali'yi, pardon Ayşe'yi ara". → No case
   covers self-correction. → **MEASURE THIS:** 10 cases; the last stated value must win, the first
   must leave no trace.
7. **Long rambles with fillers.** D49: "hmm, şey… kahvaltı yapıp babamı aramam lazım" → nothing.
   D59: third of three intents dropped. → The root was a one-shot answer with no self-check; the agent
   loop can re-read, but nothing forces it to. → **BUILD THIS:** the agent's final check is a tool,
   not a hope: before replying it lists the intents it heard and what it did with each (stored in the
   log, not shown). **MEASURE THIS:** omission rate = intents heard by an offline judge minus intents
   acted on or deliberately skipped.
8. **Emotional talk with a task inside.** "Annem yine aradı, kafayı yiyeceğim, bu hafta gitmem lazım
   galiba." → Is "galiba" a task? The product has no rule for tentative intents ("galiba", "belki",
   "bir ara"). → **EREN DECIDES:** catch quietly as an undated thing, ask, or let it go.
9. **Two people with the same name, names that are words.** "Deniz'le konuş" vs "denize gir"; "Can'ı
   ara"; two Ayşes. → Things hold a title only; no people. → **FACT:** the agent can only tell them apart
   from the titles in the view. **BUILD THIS (later):** his own names for people and things, learned from
   use (see §4), not from a contacts permission.
10. **He is wrong.** He says "perşembe" while the only matching deadline is on Friday (D51 #16: "ben her
    şeyi doğru söylüyorum diye bir şey yok"). → Should the agent follow his words or the data? The date
    resolver's "his words win" was built for dates he names, not for a thing he misplaces. →
    **EREN DECIDES** (folded into question 4 below): act on his words and say the conflict, or ask.

What failure looks like to him, in every case above: a thing that is not where he expects, found
later. That is why §2 matters more than §1.

## 2. Acting

1. **What guards a wrong but valid action?** → §54: code decides consent by the computed effect
   (unnamed things, overlaps, unplaced hours). The live errors were identity (moved or added the wrong
   "Duş"), omission (kahve) and representation (burs formu). None of them is a large effect. →
   **FACT:** the consent tier guards size; the errors he saw were about *which* and *whether*. The
   review blamed the old design for guarding what the model rarely gets wrong; consent-by-effect repeats
   it on a new axis. **BUILD THIS:** the guard for identity and omission is visibility, not consent:
   every acted turn shows where each thing went (the placing tour) and the reply names the day.
2. **Is undo enough?** → "Geri al" undoes the whole turn while the line is on screen. After it fades, he
   has to say "az önce eklediğin kahveyi sil", and after 10 minutes the conversation is gone. Errors on
   days not on screen are found days later, when the moment passed. → **BUILD THIS:** a journal of
   agent changes (turn id, what changed, when) that the agent can read by a tool (`recent_changes`), so
   "dün eklediğin kahveyi sil" works. **MEASURE THIS:** late corrections, i.e. any edit, move or drop of an
   agent-made change between 10 minutes and 7 days after it, per 100 turns. This is the wrong-action rate
   that a 120 s undo window (`TraceLog.undoWindow`) cannot see.
3. **When should it ask first?** → Each question is an open loop in his head, the opposite of offloading.
   An unanswered question: what happens to the words? Today the question dies with the conversation
   after 10 minutes. → **BUILD THIS:** an unanswered question leaves the best reading placed and marked,
   never nothing. **EREN DECIDES:** between two real readings, pick one and show it, or ask.
   **MEASURE THIS:** questions per 100 turns and the share left unanswered.
4. **Notifications.** A fixed thing gets a reminder (`product_logic.md` #59). A wrong time set by the
   agent becomes a notification at the wrong moment, the most visible error the app can make, and it
   happens outside any undo window. → **BUILD THIS:** any change that schedules a notification counts as
   "large" for consent until the late-correction rate says otherwise.

## 3. Models and the supervisor question

1. **Does testing on Sonnet hide errors that will appear on Haiku?** → Yes, by construction: every live
   failure he has seen so far was on whatever model ran that day, and none of his live sentences were
   ever run on the other model. The eval scorecard (`eval_scorecard.txt`, 45/46 at 0 ms) replays canned
   answers, so it has never measured any model. It also prices every run at Haiku rates. → **FACT:** we
   have zero data on the Sonnet–Haiku gap for his speech.
2. **What would show the gap?** → Replay. The agent's requests are pure and deterministic in bytes
   (`Agent.body`), but a turn's later rounds depend on tool results computed from his things. Replay
   needs the start state, not only the request bodies. The `developerLog` hook exists in the uncommitted
   `Agent.swift` and is wired nowhere. → **BUILD THIS:** per turn, store the start snapshot, the
   conversation so far, the words, the time, the model id and effort, every request and response, and the
   end-state diff. Then any turn can be re-run on any model.
3. **Is one run enough?** → D51 #1: the same text failed, then passed on the 2nd or 3rd try. He lives
   with each try; one run per case hides exactly this. → **MEASURE THIS:** every case 3 times per model;
   report "passed all 3" as the score, not the average.
4. **What would a supervisor see and decide?** It would see the words, the view before, the tool calls,
   the end-state diff and the reply. It could decide accept, flag (missed intent, duplicate, wrong day,
   wrong thing) or fix. A fix after his screen changed is a second voice changing things under him; a fix
   before is a blocking second call. → Estimates from the review's prices, to be measured: Haiku acting
   ~$0.001–0.002 and ~1.5–2 s; a Sonnet check ~$0.01 and +2–4 s if blocking. Haiku+supervisor costs about
   half of Sonnet alone and is slower than either. → **FACT:** an online supervisor buys little over Sonnet
   alone and brings back the two-brain shape §54 just removed.
5. **What does escalation look like instead?** → Haiku runs the loop; on a structural trigger the same
   conversation continues on Sonnet mid-turn. Triggers the code can see: a tool error, `similar_exists`,
   a date disagreement, three or more clauses, an unresolved reference, the model choosing to ask. A model's
   own "I am unsure" is weakly calibrated; do not use it. → **MEASURE THIS:** from replay data, the
   share of Haiku's serious errors that fall on triggered turns, and the trigger rate. **FACT to check
   before building:** whether thinking blocks from one model can be passed to another in the same
   conversation, or must be stripped.
6. **What else differs between models?** → Turkish voice (warmth, length, no guilt words), latency, and
   thinking tokens at effort "medium" with `maxTokens` 16000. His feel judgments are being made on Sonnet's
   pace and voice. → **MEASURE THIS:** a reply judge with a fixed rubric on both models; and **EREN
   DECIDES** nothing about feel until he has used the model that will ship for a day.
7. **Is the model version recorded?** → `TraceRecord` stores prompt versions, not the model id or effort.
   → **BUILD THIS:** model id and effort on every trace record and scorecard line; pin exact model ids.

## 4. Memory and context

1. **Within a conversation:** the messages, the drafts, and what happened by touch (`notes`). Enough for
   "bugünden kaldır" after its own question (fixes D59 #7). Missing: the focused thing (§1.4).
2. **Across days:** nothing. "Dün eklediğin" fails; his words for things are re-guessed every time. →
   **BUILD THIS:** the change journal (§2.2) and a small store of his own names ("Coffs" is a fixed
   meeting, "burs" means the scholarship form, "Ayşe" is the one in the group project), written only by
   his corrections, shown to him, deletable.
3. **What must it never remember or say?** → Venting and moods. "Geçen hafta çok yorgundun" is the
   guilt mechanic the brief forbids, and a privacy risk. → **EREN DECIDES** the line; the default should be:
   things and names yes, feelings never stored.
4. **When the view is large.** → The view is sent whenever his things change (`viewHash`). With hundreds
   of open things it grows every turn, cache hits fall (the 5-minute cache expires between his
   utterances), and a smaller model loses things in a long list. → **MEASURE THIS:** the same 20 cases
   on fake states of 30, 150 and 500 things, both models: pass rate, input tokens, latency. **BUILD
   THIS** if it degrades: the view carries today, the next 7 days and titles only for the rest; `thing`
   and a search tool fetch details.

## 5. Latency and feel

1. **What wait feels like relief?** → The arc in the brief is tension → release → order → relief. A wait
   in which things visibly settle is "order"; a still bot is "stuck". The loop can apply tools one by one.
   → **BUILD THIS:** show each applied change as it happens (the bot flies to it) while the model is
   still writing; the reply comes last. **MEASURE THIS:** time to first visible change and time to done,
   p50 and p95, per model.
2. **How long is too long?** → The review guessed 3–4 s for Sonnet with one round; tool loops with thinking
   can take 6–9 s; nobody has measured. → **EREN DECIDES** the ceiling once he sees progressive placing.
3. **What if the reply arrives when he is not looking** (offline queue placed later)? → **BUILD THIS:** a
   quiet trace on the placed thing is enough; no notification for a placed utterance.

## 6. Measurement

1. **What are we trying to measure?** "Did he have to think about it again?" Its proxy: the **untouched
   rate**, the share of turns whose result he did not undo, repeat, correct, or edit within 7 days, and
   that no offline judge flags as missing an intent.
2. **What can be measured on the phone without sending his words anywhere?** All of it: undo, repeat
   (same intent within 60 s, by the on-device hash or the words in developer mode), late corrections,
   questions left open, tool errors by code, latency, tokens, cost. Only the offline judge needs the words,
   and that runs on the Mac session from the pulled log, during testing only.
3. **Vanity data:** utterance counts, total tokens, average latency, "assistant share" (meaningless with
   one agent), pass rate on canned answers, and any single-run pass rate.
4. **Do the logs survive?** → D61 #4: his spend resets on updates. `UsageLog` and `TraceLog` live inside
   the same snapshot as his things (`Snapshot` in `Session.swift`). Anything that resets the things resets
   the logs: an unreadable snapshot after a schema change is moved aside and the app starts empty
   (`SnapshotStore.load`); a sample day writes usage into `sample_snapshot.json`, which `loadSample` erases.
   The trace is a 500-record ring, about 8 days at 60 utterances a day. → **FACT:** the counters cannot
   survive by design. **BUILD THIS:** logs in their own append-only files (one per day), outside the
   snapshot, never touched by sample switches or a failed decode; spend counted per model. **MEASURE
   THIS:** on his phone now, look for `snapshot-unreadable-*.json` in Application Support to confirm which
   cause it was.
5. **How do live failures become cases without his data in the repo?** → **BUILD THIS:** one gesture on
   the bot's line ("bu yanlış") marks the turn; the Mac session pulls the turn bundle; a rewrite keeps the
   shape (number of clauses, date words, fillers, the misheard pattern, the state shape) and replaces every
   thing and name with fake ones; the case stores the expected end-state diff and what must not happen.

## 7. Process

1. **Who notices a failure?** Today only he does, by memory, in a dictation hours later. → Flags (§6.5)
   plus the automatic signals, read by the lead once a week from the pulled log.
2. **How do we stop patching the prompt with his sentences?** → **BUILD THIS:** a test that fails if any
   4-word sequence from a case appears in a prompt file; a third of cases held out and never read when
   editing the prompt.
3. **When is a change accepted?** → When the full suite, run 3 times on the model that ships, loses no
   case that passed before, and the held-out third does not drop. The model grid (Haiku/Sonnet × effort)
   runs before any model switch.
4. **Our own house.** → Commit d0be828 ("Dictation 61 archived") deleted `Interpreter.swift`,
   `Schema.swift`, `Assistant.swift` and the old prompts while `Agent.swift` stayed uncommitted;
   `Conversation.swift` and the app at HEAD still reference `Interpreter`. **FACT:** HEAD does not build,
   because parallel runs share one working tree and a docs commit swept another run's deletions.
   **BUILD THIS:** every run stages only its own paths, or works in its own worktree.

## 8. Real use, after weeks

1. **Trust after one bad miss.** One lost "kahve" teaches him to check everything; then the app is a list
   he audits. → Weight omissions above all else in the score; one serious miss a week is too many.
2. **Stale things.** Hundreds of open undated things; "spor yap" matches a three-week-old "Spor" and the
   agent moves the old one instead of adding. → **MEASURE THIS** in the large-view cases.
3. **Drift.** Prompt edits, model updates and a growing journal change behaviour with no visible event. →
   Pinned model ids, versions on every record, weekly untouched rate by version.
4. **Model retirement.** A distributed app with a hard-coded model id breaks the day the id is retired. →
   **BUILD THIS** before any distribution: model id from a remote config with a tested fallback.

## 9. Privacy, cost, distribution

1. **Free with his budget.** Rough: a heavy user (60 utterances a day) costs ~$36 a month on Sonnet and
   ~$3 on Haiku (review's per-utterance estimates). A key inside the app can be extracted in an afternoon.
   → **FACT:** free distribution needs a small server that holds the key, with a per-device daily cap
   and App Attest, which means an account, hosting and money (each needs his yes, per CLAUDE.md).
2. **Other people's words.** Their speech goes to Anthropic under his account; he becomes responsible
   for it (a privacy policy, the App Store privacy label, Turkish KVKK). → **EREN DECIDES** whether to
   distribute beyond himself and friends.
3. **Abuse.** A free endpoint that runs a model is a free model for anyone. → Caps per device and per day,
   and the agent's tools as the only thing the server accepts.

## 10. What we are not asking

- Does he read the reply at all? If not, the reply cannot be where errors become visible; placing must be.
- What happens when the mic picks up the TV or another person?
- Who answers when he talks *about* the app ("bu yanlış oldu")? Is that a command, feedback, or a flag?
- What does the agent say when it fails, without guilt and without "anlamadım"?
- What is the offline fallback beyond holding the words (an on-device model for simple adds)?

---

## The ten findings that most change what is built or measured

1. **Nothing can answer the Haiku fear yet:** no live sentence has ever run on two models, the scorecard
   replays canned answers, and turns cannot be replayed without the start state. Build the turn bundle.
2. **Logs and spend cannot survive updates by design:** they live in the same snapshot as the things,
   which a failed decode or a sample switch resets; the trace keeps ~8 days. Separate append-only files.
3. **The consent tier guards size; his failures were identity and omission.** The real guard is
   visibility of every change, plus an omission check.
4. **One run per case hides the intermittent failure he actually lived (D51 #1).** Score "passed 3 of 3".
5. **Undo covers 2 minutes; wrong actions surface days later.** A change journal the agent can read, and
   the late-correction rate as the main wrong-action metric.
6. **HEAD does not build;** parallel runs share one working tree. Stage only your own paths.
7. **The app's "tonight" (00:00–04:00) and the agent's calendar day disagree** exactly when he unloads.
8. **No focused-thing context:** "onu" while a pop is open has no referent for the agent.
9. **Model id and effort are not recorded** on trace records; drift and model comparisons are invisible.
10. **Free distribution is a server, account and privacy decision,** not a key in the app.

## Measurement plan

| What | How | Stored | Read |
|---|---|---|---|
| Turn bundle (start snapshot, words, time, model, effort, requests, responses, end diff) | developer mode on his phone | per-day append-only file in Application Support, outside the snapshot; pulled by the Mac session; never in the repo | on every replay and weekly review |
| Untouched rate | no undo, repeat, correction or edit within 7 days, and no judge flag | derived from the log on the Mac | weekly, by prompt version and model |
| Late corrections | edits, moves, drops of agent changes 10 min–7 days after | change journal on the device | weekly |
| Omissions | offline judge lists intents in the words, compares with actions | Mac-side report | weekly; each one is a candidate case |
| Questions and unanswered share | count of asks, and asks with no answer before the conversation ended | trace record | weekly |
| Repeats | same intent said again within 60 s | trace record | weekly |
| Tool errors by code, per model | `toolErrors` | trace record | weekly and per suite run |
| Time to first visible change, time to done | p50 and p95 per model | trace record | per build |
| Tokens, cache-read share, thinking tokens, cost per model | `usage` per request | own spend file, never reset | weekly |
| Suite: end-state pass, 3 of 3, held-out third | Evals against the live API, Haiku and Sonnet × effort | scorecard committed (fake data only) | before every prompt or model change |
| Large-view degradation | 20 cases on 30/150/500 fake things | scorecard | once, then on model change |
| Haiku shadow gap | replay every bundle on Haiku × 3 | Mac-side report | weekly during testing |

## The supervisor question: the answer

**No online supervisor.** One model runs the loop. The strong model's job is offline: during testing it
audits every logged turn (missed intents, duplicates, wrong thing, wrong day) and grades Haiku's replays.
That catches the cheap model's errors before he does, without a second voice in the app and without
added latency.

**The experiment that settles which model ships:** collect at least 150 real turns with full bundles
(Sonnet live). Replay each 3 times on Haiku at low, medium and high effort, and 3 times on Sonnet for its
own consistency. Diff the end states; an Opus-class judge with a fixed rubric labels each difference as
harmless or serious; Eren checks 20 of the serious ones. Then:
- Haiku alone ships if its serious errors are within 1 per 100 turns of Sonnet's and it passes 3 of 3 on
  at least 95 % of turns.
- Otherwise, test escalation: if the structural triggers (§3.5) catch at least 80 % of Haiku's serious
  errors while firing on at most 25 % of turns, ship Haiku with mid-turn handoff to Sonnet.
- Otherwise Sonnet ships, and the cost question goes to Eren with the measured numbers.

## Questions for Eren

1. Is the app for you and a few friends, or for anyone, free on your budget? (It decides server, account, privacy.)
2. While testing, may your words, the model's answers and the state at each turn be kept on the phone and pulled by the Mac, never into the repo?
3. If it is unsure between two readings, should it pick one and show you where it went, or ask first?
4. "Galiba", "belki", "bir ara": catch it quietly as a thing, ask, or let it go?
5. Would you mark a wrong turn with one gesture on the bot's line, knowing each mark becomes a test case?
6. Across weeks, may it remember your names for things and people, but never your moods?
7. Once you watch things being placed while it thinks, how many seconds feel too long?
