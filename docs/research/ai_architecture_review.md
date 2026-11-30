# AI architecture review: from zero

Independent review, 2026-11-30. Asked for in dictation 60. Written from the code in
`ios/OffloadKit` and `ios/OffloadCore`, the live-test dictations 49, 51 and 59, and the
ledger. The builders' documents were read as claims to test, not as conclusions.

Short answer: the safety core is good and should stay. The way the model is wired to it is
wrong for this product. Two brains with a classifier at the door, a stateless first brain
and a one-shot JSON answer with no feedback cause most of what Eren saw. Move to one agent
that acts through tools, with the guarantees inside the tools. Then measure, instead of
patching the prompt after each complaint.

---

## 1. What exists today

Every utterance is held in a queue, then goes to the **fast path**: one call. The model
returns one JSON object `{route, why, ops[]}` against a flat 23-field schema written into
the system prompt. Code decodes it strictly, resolves dates from his words, dry-runs it,
and applies it, unless the dry run changes things he did not name (then a card asks). If
the model says `route: "assistant"`, or nothing could be placed, the ops are thrown away
and the same words go to the **assistant path**: a tool loop (view, thing, simulate,
propose, ask, reply, apply, undo) that can never change anything itself; it can only
propose a draft, and the change happens on his yes. For 120 s after the assistant spoke,
or after an undo, his next words skip the fast path.

```
words ─► queue ─► FAST (1 call, JSON ops, no memory)
                    │ decode fail ─► repair call (same JSON again)
                    │ route=place ─► dates by code ─► effect gate ─► apply │ card
                    │ route=assistant, or nothing placed
                    ▼
                  ASSISTANT (loop ≤5 requests: view/simulate/propose/ask/reply)
                    └─► card ─► "Evet" ─► apply (code)
```

**The model's job:** in the fast path, a parser: map words to ops, copy dates from a table,
write one 140-character line, and classify the utterance. In the assistant, a planner that
may suggest but never act. **Code's job:** everything else, including deciding whether the
model is allowed to talk at all (the routing), and replacing the model's words with a
template when a filter does not like them.

That is the "model as a carrier" Eren distrusts. His reading is correct.

## 2. Failure modes, with evidence

| # | What he saw / what the code does | Evidence | Tuning or structural |
|---|---|---|---|
| F1 | **No memory between turns in the fast path.** The model asked "tamamen mi bırakayım, bugünden mi?"; he *said* "bugünden kaldır"; it answered "tam anlayamadım". A spoken answer to a fast-path question goes in as a fresh utterance with no question attached. Only a *tapped* choice carries the question. | D59. `Session.swift:267-277` (listening from `.unclear` sets neither `answering` nor `answeringAssistant`), `:403-420`, `:369-376` | Structural |
| F2 | **Duplicates.** "Duşu dünden kaldır bugüne al" added "Duş" and "Duş al" to tomorrow. Nothing in code checks identity; it lives only in prompt rules. Code checks dates very carefully. It does not check the thing the model actually got wrong. | D59. `fast_system.txt:25,39`; `Reducer.swift` has no similar-title check | Structural (a one-shot answer gets no feedback such as "a Duş already exists") |
| F3 | **Missed actions.** "…akşam arkadaşımla kahve içmeye çıkacağım" was dropped; in D49 "kahvaltı yapıp babamı aramam lazım" produced nothing. One shot, 23 optional fields, no self-check. Each miss became a new prompt rule quoting his words. | D49, D59. `fast_system.txt:27,28,34` | Half tuning, half structural (no loop to notice "I handled 2 of 3") |
| F4 | **The model sees different data than he sees on screen.** Burs formu is on today's screen because its deadline passed, but `not_today` throws `notOnToday`, because in the data it is not "on today". The model cannot know that. The fix was another prompt rule. | D59. `Reducer.swift:388`; `fast_system.txt:30`; `Prompt.swift` `compact` has no "shown today because overdue" | Structural (representation) |
| F5 | **"Anlamadım" on correct input, fixed by retrying.** It fails at random, and a retry works. This fits a format failure (malformed JSON or a grammar timeout), not a failure to understand. The 23-field schema could not be compiled as structured output (25 s timeout), so it was moved into the prompt, and then a repair turn was added. | D51 #1 (never diagnosed: ledger says the evidence was not read). `Interpreter.swift:137-141,170-173` | Structural (big flat schema in free text) |
| F6 | **Silent partial loss.** If some ops are rejected and some apply, the rejected ones vanish, and the model's `say` is still shown. That line may claim the lost ones. The T50 fix covers only the case where *all* are rejected. | `Session.swift:729-733` vs `:718-728` | Structural for the gate design |
| F7 | **His words are swapped for templates.** An assistant reply that trips the filter (a 5th sentence, 361 characters, the substring "görev" in "görevli", "hadi" in a quote) is not sent back to be rewritten. It ends the turn with `nil`, and the app shows a stock line. | `Conversation.swift:134,214,224,327-340` | Tuning (an easy fix: return a tool error) |
| F8 | **Two hops for anything that is not a capture.** A question or worry first costs a fast call whose ops are then thrown away, then the assistant loop. That is twice the latency, and the first call does nothing for him. | `Session.swift:665-668,705-707` | Structural |
| F9 | **The assistant cannot just do a small thing.** Inside the 120 s window, even "akşam kahve ekle" goes to the assistant, which can only propose. He has to say yes to a one-item add. That feels like a command system. | `Session.swift:415-416`; `assistant_system.txt` "you never write his things yourself" | Structural (role split) |
| F10 | **Instructions contradict each other** after a day of patches: ROUTE says to send venting to the assistant, and rule 1 says venting gets "Duydum." The `reply` tool says "one or two sentences", and the system prompt says up to four. | `fast_system.txt:9` vs `:34`; `assistant_tools.json:103` vs `assistant_system.txt` VOICE | Tuning, but a symptom |
| F11 | **Undo from the assistant can undo the wrong thing.** The conversation gate checks *its own* last apply. The session then undoes `lastUndo`, which may be a later tap or capture. | `Conversation.swift:232-234` vs `Session.swift:591-596` | Bug |
| F12 | **Step limit becomes a failure.** 5 requests or 3 simulations per turn, and then "step limit" leaves the words on stage. | `Assistant.swift:33,50`; `Conversation.swift:17-18` | Tuning |

**The patching pattern is itself the main signal.** Since midnight there have been 66 commits.
The fast prompt went `.1 → .2 → .3` in one morning. Each version added a rule quoting the
last failure word for word ("duş", "kahvaltı yapıp babamı", "arkadaşımla kahve", "dünden
kaldır"). None of these utterances is in the eval set (`Evals/cases.jsonl`, 46 cases: no
"kahve", "babam", "burs", "dünden"). So a fix is never checked against a case, and nothing
shows what each new rule broke. When every complaint is answered with a new rule, the
structure is wrong: the model is asked to be right in one shot with no feedback, so it has
to be told every case in advance.

## 3. Designs considered

Typical utterance for comparison: *"Duşu yarına al, bugüne bilgisayar temizliği ekle, akşam
arkadaşımla kahveye çıkacağım."* Prices per MTok (Anthropic pricing, cached in the API
skill 2026-11-03, matching `Usage.swift`): Haiku 5.5 $0.10 in / $0.50 out / $0.01 cache read;
Sonnet 5.5 $2 / $10 / $0.10. Token counts are estimates: about 3–5K cached prefix, 2–3K fresh,
300–600 out including thinking. Latency is an estimate to be measured.

| | (a) Two paths, tuned | (b) One agent, free in tools (his idea) | (c) One agent, tools act, code sets the consent tier (recommended) |
|---|---|---|---|
| Flow | fast JSON ─► apply; else ─► assistant loop | model reads state, calls add/move/close…, gets results, replies | same as (b); each write tool applies *or* returns "needs his yes" based on the code-computed effect; the reply is checked after the actions succeed |
| Requests per capture | 1 (+1 repair, +loop if routed) | 2 (act, then reply) | 1 in the happy path (actions + `say` in one message, `say` accepted only if every action succeeded); 2–3 on any error |
| Latency, capture | Haiku ~1.5 s, Sonnet ~3 s; routed turns ×2 | Haiku ~3 s, Sonnet ~6 s | Haiku ~1.5–2 s, Sonnet ~3–4 s; errors add a round |
| $ per utterance | Haiku ~$0.0005; Sonnet ~$0.008; routed Sonnet ~$0.03 | Haiku ~$0.002; Sonnet ~$0.03 | Haiku ~$0.001; Sonnet ~$0.015–0.025 |
| Heavy day (60 utterances) | Sonnet ~$0.6 | Sonnet ~$1.8 (~$55/month); Haiku ~$0.12 | Sonnet ~$1.2 (~$35/month); Haiku ~$0.06 |
| How it fails, as he sees it | "anlamadım", a duplicate, a missed item, a template line; he repeats himself | it does something odd but says so; undo fixes it | same as (b), and big changes never happen silently |
| Undo / consent | per utterance; effect gate; assistant proposes only | must be built into the tools, or it is lost | turn journal: every write in one turn is one undo; the effect (existing `Simulator`) decides apply-now or card |
| Memory | none in fast; conversation in assistant | one conversation | one rolling conversation (last N turns + current view) |
| Testing | ops-match on canned answers | end-state diff + judged reply | end-state diff + judged reply + consent cases |
| Code that survives | all | Core all; tool loop ~70%; fast path, routing, `FastSchema` go | same as (b), plus `Simulator` and the effect gate become the consent tier |

**(a) Keep and tune.** This is the cheapest per call, and it is fast for plain captures. But
F1, F4, F6, F8 and F9 come from the structure. Tuning can make the fast path stateful (send
the last question and the last two turns), fix F6 and F7, and add identity checks. You would
still have two characters, a classifier that must guess before anything happens, and a
parser that never sees the result of what it did. Expect the patching to go on.

**(b) His original idea, as stated.** One agent that reads his things, acts through tool
calls, sees the results and replies in its own words. This fixes F1–F5 and F8–F9 by
construction: memory is the conversation; a duplicate is caught when `add` returns "similar
open thing: n12 Duş"; a missed item can be noticed because the model sees what it did; the
schema becomes small per-tool schemas, which can be `strict` (the 24-optional-field limit
that forced the schema into the prompt applies per request, and per-op tools have few
optional fields). Taken literally ("free"), it loses the one thing Eren asked for from the
start: nothing big changes without his yes. It also costs an extra round trip on every
capture.

**(c) Recommended hybrid.** This is (b) with two changes. (1) The write tools apply small
changes at once, with the undo kept by code, and turn big ones into a card. The rule is the
code's existing `Effect.needsConsent` (things he did not name, unplaced hours, overlaps),
not the model's opinion. (2) The model may put a `say` in the same message as its actions;
code shows it only if all of those actions succeeded, otherwise it sends the errors back and
the loop continues. A clean capture is one request. A messy one corrects itself instead of
saying "anlamadım".

I also considered **(d) fast path first, then the agent repairs its result** (fast JSON,
then a second model that checks the result against the words). This adds a second judgment
on every utterance, and it is still not one character he talks to. Rejected. **(e) An
on-device classifier as the router**: Turkish quality is unknown, and it keeps the two-brain
split. Rejected.

## 4. What truly needs code

| Guarantee | Needs code? | Where it should live |
|---|---|---|
| Nothing he says is lost (queue before the call) | Yes | as now |
| Ids minted by code; unknown ids refused | Yes | inside tools (as now) |
| Idempotency (retry never applies twice) | Yes | utterance/turn id on the journal |
| Undo of one whole turn | Yes | turn journal of `Outcome`s; one "Geri al" |
| Consent before large effects | Yes, decided by computed effect | tool returns `needs_consent` + card; code applies only on his yes |
| State invariants (a work has no clock time, fixed entries are not ticked…) | Yes | reducer errors as tool results, with hints |
| Date arithmetic | Partly. The table resolver is good; "his words win" is right | tool resolves `when_said`; if it disagrees with the model's value, the tool says so and the model asks |
| Identity / duplicates | Soft code check | `add` returns close matches; the model decides |
| Tone hard limits (no "!", no emoji, no guilt words) | Yes, as feedback | an error to rewrite, **never** a silent template |
| Sentence count, length, warmth | No | prompt + eval judge |
| Routing (who answers) | No | one agent |
| "Model never computes dates" + `when_said` copied twice for every date | Distrust | keep the words for the resolver, drop the double bookkeeping in the prompt |
| `knownIDs` "must have been shown" gate | Mild distrust | keep (cheap), but `view` should be free and wide |
| 3-simulation / 5-request caps | Cost guard | raise to ~8 while testing; on hitting it, reply honestly ("bunu toparlayamadım") |
| `disable_parallel_tool_use: true` | Distrust that costs latency | allow parallel calls; three adds in one message |

The builders guarded what the model rarely gets wrong (date math, JSON shape) and left
unguarded what it got wrong live (identity, completeness, context). The core's validation
is right. Using it as a *gate on the model's output*, instead of as *tools the model uses
and learns from*, is what made it feel like a command system.

## 5. Process: improving by evidence

1. **Full log while testing.** §53 promised complete requests and answers on the device in
   developer mode. The code does not have it (only a salted hash, with words off by default:
   `Trace.swift`). Build it first: every request body, response, tool result, latency and
   the end-state diff, in a ring file pulled by the Mac session, never committed. Without
   it, D51 #1 can never be explained.
2. **Every complaint becomes a case before it becomes a fix.** A case holds the start state
   (snapshot), the words, the time, the expected *end-state diff*, and what must not happen.
   Ops are not the expected output, because many op lists are correct. Fake data replaces
   his real tasks before the case is committed.
3. **Grade the result, not the shape.** State diff for actions. An LLM judge with a fixed
   rubric for the reply (answered what he said, no guilt, no praise, ≤4 sentences, says
   what it changed). The current scorecard grades canned answers, so it tests the harness,
   not the model (`eval_scorecard.txt`: 45/46 at 0 ms). It also prices every run at Haiku
   rates even when the model is Sonnet (`Evals.swift:69`).
4. **No prompt change without a before/after scorecard** on the live suite, with a held-out
   third of cases that are never quoted in the prompt. This rule ends the overfitting to
   his literal words.
5. **Model grid.** The same suite on Haiku/Sonnet × effort low/medium: pass rate, p50/p95
   latency, $/utterance. Haiku returns when it is within an agreed margin on the suite, not
   when it "feels right".
6. **Implicit failure signals in the trace:** undo within 2 min, the same words said again
   within 1 min, a card declined, "hayır/yok" as the next words. Review them weekly; each
   one is a candidate case.

## 6. Recommendation

**Design (c): one agent, tools that act, code-owned undo and consent by effect, Sonnet 5.5
while testing.**

Migration:
1. Developer log (§5.1) and 20 cases from D49/D51/D59 with fake data. Run them on today's
   system for a baseline. (Half a day. Nothing changes for him yet.)
2. Fix the cheap bugs now, whatever comes next: F6 (show the code's summary, not the model's
   `say`, when anything was rejected), F7 (filter failure goes back to the model as an
   error), F11 (undo by turn id), F10 (remove the contradictions).
3. Turn the assistant tools into acting tools: `add`, `edit`, `move`, `close`, `drop`,
   `restore`, `not_today`, each a small strict schema, each going through `Reducer` and
   `Simulator`. Each returns the applied change, or `needs_consent` with a draft, or a typed
   error with a hint and close matches. `propose` stays for multi-thing plans. Keep
   `view`/`thing`. Add a `say` that code holds until the turn's actions succeed.
4. One system prompt: the character, the voice, how to read the view, when to ask. Send the
   view as he sees it (today's list including overdue items, with a reason marker).
5. Route everything to the agent. Remove the fast path, `FastSchema`, the route field and
   the 120 s window. Keep the `Interpreter` file for an offline-replay fallback only if the
   measurements ask for it.
6. Run the suite on Sonnet and Haiku. Ship Sonnet to his phone. Compare weekly.

What to measure: end-state pass rate on the suite (target ≥95% on capture cases, ≥90%
overall); "anlamadım"-type outcomes per 100 utterances (target <2); undo-within-2-min rate;
p50 capture latency (target ≤3 s on Sonnet, ≤2 s on Haiku); $/utterance; how often he
repeats himself.

What would change my mind: if p50 capture latency on the agent stays above ~4 s and he says
it hurts, put a thin fast lane back: Haiku in the *same* agent loop, with Sonnet only for
turns that fail or ask. If acting tools produce surprising changes that he undoes often
(more than 5%), lower the threshold for consent.

Where the builders were right: the pure core (reducer, typed errors, undo, idempotency,
the date resolver with "his words win"), the queue before the call, simulate and effect
computed by code, draft ids tied to the state hash, prompt files with versions, and a
trace from the start. Where they were wrong: the two-brain split with a model-guessed route;
a stateless first brain; a one-shot JSON answer with no feedback; guards placed on the
model's output instead of in its tools; silent replacement of the model's words; an eval
set of canned answers; and fixing live failures with rules that quote his words.

## 7. Questions only Eren can answer

1. A small change he named ("duşu yarına al", "kahve ekle"): do it at once with Geri al,
   or always show it first? (The design assumes at once.)
2. How long can he wait after speaking, with the bot visibly thinking, if it gets it right:
   2 s, 4 s, 6 s?
3. While testing, may his real words and the model's full answers be kept on the phone and
   pulled by the Mac session (never into the repo)?
4. May the sentences that failed for him become test cases, rewritten with fake things but
   the same shape of speech?
5. When the agent notices something he did not ask about (two deadlines on Thursday) right
   after a capture, should it say so then, or only when he asks?
