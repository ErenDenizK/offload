# The assistant: behaviour, routing, tools, context, offers

Design for decision log §47 (decided in message 39): B, a conversational assistant, is the core;
A, the one-call capture, stays as the fast path; C is quiet (one line on opening); notifications
ASK with a ready suggestion. D (voice-to-voice) later. Text only; nothing here is built yet.
Judged against: "Söyle, unut, ben tutuyorum"; short and result-focused, not a chat app (DL §5);
the question rule (clear instruction: do it; open request: propose with ready answers); choices are
big options, not bubbles (design brief §5); his fear of "deciding by code" (T37-02): code is tools
and validation, generic, never a list of phrases. **[V]** = read in the official Claude docs on
2026-11-29 (links at the end); **[U]** = unverified or an estimate to measure.

## 1. Behaviour contract

**Speaks** only (a) in answer to something he said or tapped, (b) once on opening when an offer
exists (§5), (c) in an asking notification (§6). Otherwise silent: no greeting, no recap, no
"anything else?", no follow-up after a placing.
**How much:** at most two sentences and about 140 characters per turn; one question per turn, never
two; a question always comes with 2 to 4 ready answers, and speaking or typing is always allowed
instead. A list is shown by the UI (home, day line, proposal rows), never read out as text.
**Never says:** praise or verdicts ("harika", "aferin", "iyi gidiyorsun"); lateness or debt
("geride kaldın", "gecikmiş", "kaçırdın", "yetişmen lazım"); counts of misses or of things; history
or streaks ("üç gündür"); orders or coaching ("hadi", "odaklan", "başla"); "görev"; "!"; emoji;
his name; apologies longer than a clause; anything about itself ("ben bir yapay zekayım").
A fact about a passed date is allowed as a plain fact, once ("Pazar geçti"), never as blame.

**Proposal.** Any change he did not name exactly is a proposal, not an action. It has three
parts: the bot's one line (why, in his terms), the effect rows computed by code from a dry run
(what moves where; the day line behind the blur shows the same as ghosts), and answers:
`Evet` / `Hayır` / `Başka` (Başka opens the mic for "yok, perşembe olsun"). Answers may be named
for the move (`Yarına al` / `Kalsın` / `Başka`). Nothing changes until "yes".
**Yes is atomic and undoable.** A proposal holds one draft: a batch of core ops, the hash of the
state it was simulated on, and its predicted result. On yes, the reducer applies the whole batch
as one utterance (`Reducer.reduce(... utterance: draftID)`), so it is idempotent and undone by
one `Reducer.undo(outcome)`. If the state changed since the dry run (hash differs), the app
re-simulates; if the effect is the same it applies, if not the card updates and asks again.
After applying: the placing tour (bot flies to what changed) and "Geri al" for the usual window.

Ten situations (Turkish UI lines; [chips] are tappable answers):

| Situation | Path | Bot |
|---|---|---|
| Plain capture "süt almam lazım" | A | Sütü ekledim. |
| "bu hafta nasıl" | B | Hafta sığıyor; perşembe dolu, cuma açık. |
| "bu haftayı planla" | B | Raporu salı ve çarşamba akşamına koydum, perşembe boş kalıyor. Böyle mi? [Evet] [Hayır] [Başka] |
| Overloaded day | C / B | Bugüne hepsi sığmıyor. Provayı yarın sabaha alayım mı? [Yarına al] [Kalsın] [Başka] |
| Deadline tonight | C / B | Rapor bu akşam teslim; önünde iki saat boş var. Akşamı ona ayırayım mı? [Ayır] [Kalsın] |
| He says "yapamadım" | B | Tamam, duruyor. Yarına mı alayım? [Yarına al] [Gün seç] [Bırak] |
| Ambiguous date "haftaya salı" | A (core question) | Hangi salı? [1 Aralık] [8 Aralık] |
| Not understood | A | Tam anlayamadım; söylediklerin duruyor. |
| Return after days | C | (header: Yokken her şeyi tuttum.) Only if something passed: Pazar geçti, sunum açık. Yeni gün seçelim mi? [Gün seç] [Bırak] [Sonra] |
| Empty day | silent | (header: Bugün açık.) If he asks "ne yapsam": Bugün açık. Bekleyenlerden faturayı bugüne alayım mı? [Al] [Kalsın] |

## 2. Routing: small first, escalate by its own judgement

One mechanism, no keyword list: **every utterance goes first to the fast path** (today's
`Interpreter`, `claude-haiku-5-5`, structured output). Its schema gains two fields:
`route: "place" | "assistant"` and `why: question | plan | change_plan | conflict | unsure`
(the reason is for tests and logs, never branched on). The prompt defines the boundary by the
question rule, not by words: a clear instruction about named things is `place`; a question, a
request to plan or re-plan, anything whose answer depends on the whole picture is `assistant`.
On `assistant` the fast path's ops are discarded and the same transcript goes to B (one consent
covers everything, including a capture said in the same breath).

Two code rules decide by **state and effect, never by phrase**:
1. **Conversation continuity:** while a proposal or question is open, or within 2 minutes of the
   assistant's last turn, or right after he undid a placing, the next utterance goes straight to B
   ("evet", "yok perşembe olsun" need no classifier).
2. **Effect gate:** a fast-path batch whose dry run changes things he did not name (re-planned
   shares of another work, `unplaced` > 0, a fixed entry overlap) is not applied silently; the same
   draft becomes a proposal card. No model call; the planner already knows.

| Option | Cost / day (heavy) | Capture latency | Verdict |
|---|---|---|---|
| Keyword list | 0 | fast | Brittle; the "deciding by code" he fears |
| Always the assistant model | ~20x more on captures | +2–4 s on every capture [U] | Capture must feel instant |
| Small first, `route` field (chosen) | +0 on captures | unchanged; +1–2 s only when escalating [U] | Waiting is fine before a proposal |
| Both in parallel, keep one | ~2x | fast | Pays twice for the rare case |
| On-device classifier | 0 | fast | Turkish quality unknown (tech_ai_dictation B) |

**Models and prices** [V, pricing page, per million tokens]:
`claude-haiku-5-5` input 0.10, output 0.50, 5-min cache write 0.125, cache read 0.01 (prompts up
to 100K tokens). `claude-sonnet-5-5` input 2.00, output 10.00, 5-min write 2.50, cache read 0.10.
Tool use adds a 286-token system prompt on both with `tool_choice: auto` [V]. Sonnet 5.5 rejects
forced `tool_choice` (`any`/`tool`), so B uses `auto` plus `strict: true` on every tool and steers
from the prompt. B runs Sonnet 5.5 at effort `low` first (raise to `medium` only if the canned and
real evals show weak plans); A stays Haiku at `low` as today.

**Tokens and cost** [U, estimates; `UsageLog` measures the truth, `Pricing` needs a Sonnet row]:
- A call: ~1.5K cached system (read 0.01) + ~1.5K fresh (now, table, ~40 things, transcript) +
  ~300 out with thinking. About **$0.0003**.
- B exchange (one utterance to one proposal): one cache write per session of ~4K (tools + system,
  ~$0.01), then 1–2 requests of ~6K cached + ~1.5K fresh in + ~500 out. About **$0.015**.
- Light day (15 captures, 1 conversation of 2 exchanges): **~$0.05** (about $1.5 a month).
- Heavy day (60 captures, 3 conversations, 10 exchanges): **~$0.20** (about $6 a month).
**Latency budget** [U, to measure]: A p50 ≤ 2 s; a B proposal p50 ≤ 5 s (Haiku ~1.5 s + one Sonnet
request ~3 s). While waiting the words stay large on the stage and the bot shows its thinking
motion; no spinner and no text before 8 s; at 8 s one line "Bakıyorum."; at 25 s the words are held
(§7).

## 3. The tool loop (B)

The assistant never writes state. It reads, tries, and proposes; the app applies on his yes.
All tools are `strict: true` (inputs always match the schema and the tool name is always valid [V]).

| Tool | Does | Consent |
|---|---|---|
| `view(from, to)` | compact days beyond the first 14, or one thing's full detail by id | free |
| `simulate(ops)` | dry-runs the core ops on a copy: per-day hours before/after, what moved, `unplaced`, rejections, date questions; returns a `draft_id` | free, changes nothing |
| `propose(ops, line, answers)` | dry-runs again and, if valid, shows the proposal card; ends the turn | free (showing is not changing) |
| `ask(question, answers[2-4])` | one question with ready answers; ends the turn | free |
| `reply(text)` | one or two sentences; ends the turn | free |
| `apply(draft_id)` | applies the shown draft | **code-gated**: only the draft on screen, only after a user turn that came after it, only if the state hash still matches |
| `undo()` | undoes the last applied draft of this conversation | gated to a user turn after it; shown as "Geri aldım." with [Yine de uygula] |
| `remember(fact)` | shows "Bunu aklımda tutayım mı?" with the fact | **his yes** (§4) |

`ops` reuse the core's operation schema exactly (`Schema/operations.schema.json`: add, edit, close,
close_part, not_today, move, drop, restore, close_work), so A and B share one validator. Tapping
`Evet` applies directly without a model call; `apply` exists only for a spoken yes.
**Steps:** at most 5 model requests and 3 `simulate` calls per user turn; the usual turn is one
request (view already in context, `propose` dry-runs itself). Past the limit: "Bunu şimdi
toparlayamadım; söylediklerin duruyor." and the words stay.
**Validator errors back to the model:** a `tool_result` with `is_error: true` [V] whose text is
typed and instructive, one line per rejected op, e.g. `op 2 move n9: unknownID; ids in view: n1..n14`,
`op 1 move n3: isAWork; use not_today or edit deadline`, `date "haftaya salı": two readings
2026-12-01, 2026-12-08; ask him`. The ops that passed are named too.
**Hallucinated ids are impossible by construction:** the model can only change anything through a
`draft_id`, drafts are minted by code only from ops the validator accepted against the live state,
and a draft dies when the state hash changes. A made-up id fails in `simulate` and never reaches
the card. Dates keep the core rule (his words win over the model's value, DL §46).

## 4. Context and instructions

**Request layout** (render order tools → system → messages [V]):
1. `tools`: the eight definitions, frozen bytes (sorted keys). Cached.
2. `system`, frozen per language: (a) who it is and the product law; (b) the behaviour contract
   of §1 with its hard limits; (c) how to use the tools (read the view, prefer one `propose`, never
   promise an action without `apply`); (d) the voice: ten example turns; (e) date rule (copy from
   the table, send his words). One `cache_control` breakpoint after it. Cached (minimum cacheable
   prefix 512 tokens on Haiku 5.5 and Sonnet 5.5 [V]; ours is ~4K).
3. `messages[0]` (user), built by code at the start of a conversation: now line, 14-day date table,
   the compact view, the memory facts, then his words. Automatic caching extends the cache over the
   growing conversation [V]. Never edited afterwards: the conversation is append-only.
**Compact view** (sorted JSON lines, ~1.5–2.5K tokens): for today and the next 13 days, one line per
day with weight, free hours, share hours, fixed entries (title, start, end), things on that day
(id, title, kind, deadline); then deadlines nearest first; works with total, done and `unplaced`;
up to 15 waiting things by title; things closed today (so "geri aç" works). At most 60 things in
full; beyond that the farthest days collapse to their day line and `view` reads more. No history
beyond today: "bu hafta nasıl" is answered from the coming days, which is what he means.
**Conversation memory:** one conversation lasts while the stage is open or until 10 minutes of
silence, at most 12 turns (then code starts a new one, seeded with a one-line summary written by
code from the applied drafts). After it ends only the stage's fading log keeps the recent lines
(design brief §5); the request history is dropped. No permanent chat archive.
**Durable memory:** at most 20 facts of at most 120 characters about how he likes his time,
only through `remember` and his yes: "Akşamları çalışmayı seviyor." "Cuma öğleden sonra boş değil."
"Sabah 10'dan önce bir şey koyma." Never health, moods, other people's details or anything he only
vented. Stored in the snapshot file on the device; shown in Settings › "Aklımda tuttuklarım" as
plain lines, each deletable with one swipe, plus "Hepsini unut". Sent only inside `messages[0]`.
**Never sent:** audio, the API key (header only), closed things older than today, deleted facts,
the usage log, notification history, anything from other apps.

## 5. Quiet C: the line on opening

Produced **by code, not by the model**: an `Offers` function reads the planner and `DaySummary`
(the same facts as header_voice.md) and returns at most one offer, first match wins: a deadline on
the header day whose work does not fit the free hours; the header day does not fit; something with
a date passed while he was away; a fixed entry he added overlaps another. Each offer is a ready
draft (simulated) plus a String Catalog line and answers, e.g. "Bugüne hepsi sığmıyor. Provayı
yarın sabaha alayım mı?" [Yarına al] [Kalsın] [Başka]. A tap applies; `Başka` opens B with the
offer as context. Why code: free, instant, offline, the same every time, and it decides from the
plan's facts, never from his words. The model joins only when he answers with words.
**When it changes:** recomputed on every open and after every change; shown at most once per offer
per day (dismissed or answered, it does not come back that day); never when the header already says
the same thing and no move exists. No offer, no line: the bot stays the plain ball.

## 6. Asking notifications

**Triggers** (all computed from the planner at scheduling time, each with a ready draft):
1. A change he made moved something onto a later day he has not seen: morning of that day,
   "Perşembe değişti: raporu cumaya aldım. Böyle kalsın mı?" [Kalsın] [Geri al].
2. Today's share is still open at 19:30 and tomorrow has room: "Raporun bugünkü kısmı duruyor.
   Yarına ekleyeyim mi?" [Yarına ekle] [Bugün bakarım].
3. A deadline tomorrow whose remaining hours do not fit tomorrow: at 18:00 the day before, "Rapor
   yarın teslim, kalan kısmı yarına sığmıyor. Bu akşama bir saat koyayım mı?" [Koy] [Kalsın].
4. A fixed entry moved or now overlaps: "Perşembe 14:00'te iki şey çakışıyor. Hangisi kalsın?"
   [Ders] [Randevu] (opens that day if he taps the body).
**Forbidden:** counts ("3 şey kaldı"), "yapmadın", "kaçırdın", "unutma", streaks, history, sound,
badges, follow-ups to an unanswered one, anything that only asks him to open the app.
**Caps:** at most one asking notification a day and three a week; none when the same offer was
declined in the last 3 days; quiet outside `dayStart`–21:30 and during his fixed entries. Fixed-entry
reminders (product logic 59) are separate and not counted.
**Answers apply as ops:** each notification category carries actions whose identifiers map to the
draft's id; the app, woken in the background by the action, re-simulates against the current state,
applies through the reducer (idempotent by draft id), and reschedules. A changed effect does not
apply blind: it becomes a quiet offer on the next open. No model call, so answers work offline.
**iOS mechanics** [U, Apple docs to confirm in the build]: `UNUserNotificationCenter` local requests
with calendar triggers; `UNNotificationCategory` with background (non-foreground) actions; no sound,
interruption level passive except trigger 3; titles hidden on the lock screen when previews are off.
The app cancels and reschedules all asking notifications after every state change, so a pending one
is always computed from the latest state; iOS caps the pending count per app, so only the next 7 days
are scheduled. **What needs a server and is not done:** recomputing a notification at fire time,
waking the app on a schedule reliably (background refresh is opportunistic), and anything driven by
the outside world. Because every change to his things happens in the app, scheduled text stays true
except for what time alone changes, which the triggers above account for.
**Off switch:** Settings › "Sorarak haber ver" (one switch); permission is asked the first time an
offer would be sent as a notification, with one sentence why, never at first launch.

## 7. Failure and trust

- **Offline / no key / spend limit / busy:** as today, the words are held in the `OfflineQueue`
  before any call and placed later; B is not retried in the background (a proposal needs him), so a
  held B utterance comes back on the stage on the next open: "Bunu sormuştun; şimdi bakayım mı?"
  [Bak] [Kalsın]. Offers and notification answers work offline (no model).
- **Timeouts:** 25 s per request; a turn that times out keeps its words and nothing applies.
- **Refusal** (`stop_reason: "refusal"`): no change, "Bunu yapamıyorum; söylediklerin duruyor."
  Sonnet 5.5 can fall back server-side; to check on the refusal page before building.
- **Wrong intent, one tap back:** a fast placing he did not mean has "Geri al" and the next words go
  to B (§2 rule 1); a proposal he did not want is one `Hayır` and nothing changed; an applied draft
  has "Geri al" and `undo()`.
- **Malformed model output:** strict schemas make it rare; any undecodable tool input is an
  `is_error` result, never a guess.
- **Privacy:** Settings says plainly: what he says, the coming two weeks of his things and his
  remembered facts go to Anthropic with his own key; audio never leaves the phone.

## 8. What to build first

All in `ios/OffloadKit` (and `Draft` in OffloadCore), pure Swift, tested on Linux with a canned
`Transport` that returns scripted Messages API responses.
1. **Route:** `route`/`why` in the fast schema; `Session` branches to an `.assistant` phase;
   continuity rule; effect gate turning a fast batch into a proposal.
2. **Draft:** `Simulator.simulate(state, ops, now) -> Draft` (ops, state hash, per-day diff,
   unplaced, rejections, date questions); `apply(draft, state)` through the reducer with the draft
   id as utterance id.
3. **Assistant loop:** tool definitions, `ToolExecutor` (pure: state, drafts, tool_use -> tool_result),
   `Conversation` state machine with effects like `Session` (no I/O, no clock), step limits.
4. **Offers + notification plan:** `Offers.first(state, now)`, `AskPlan.schedule(state, now,
   settings, history) -> [ScheduledAsk]` with caps and quiet hours; action id -> draft.
5. **Memory facts:** add, list, delete, inclusion in `messages[0]`, limits.
**Canned test cases:** plain capture stays on A; a question escalates and A's ops are discarded;
"evet" during an open proposal goes to B without A; tap Evet applies atomically and one undo
restores the exact state; state changed between proposal and yes (re-simulate, same and different
effect); hallucinated id in `simulate` returns `is_error` and the model's retry with a real id
succeeds; `apply` with a stale or unseen draft is refused; step limit reached keeps the words;
`propose` with ops the validator rejects never shows a card; fast batch that re-plans another work
becomes a proposal; reply with "!" or three sentences is replaced by a template line; refusal and
`max_tokens` mid-loop change nothing; offline B utterance is held and returns as an offer; offer
dedup per day; notification caps, quiet hours and the class window; notification action re-simulates
and applies offline; a declined offer is not sent for 3 days; memory fact needs a yes and is deleted
from the next request; request bytes snapshot (tools and system identical across calls).
**Minimal SwiftUI:** the conversation on the existing stage (bot lines in the lyric fade, his
words, the log above); the proposal card (pop design A: one line, effect rows, big answers; ghosts
on the day line behind the blur); the opening offer beside the bot; notification categories,
actions and the permission sentence; Settings: "Sorarak haber ver" and "Aklımda tuttuklarım".
**Needs a real API key to verify:** routing accuracy on his real utterances (the 24 capture cases
plus about 20 new question and planning lines), proposal quality at Sonnet effort `low` vs `medium`,
latency p50/p90, cache hits (`cache_read_input_tokens` > 0 from the second request), cost per day
from `UsageLog`, refusal rate. Budget: well under the $5 test limit.

## 9. Open questions for Eren

1. "Sorarak haber ver" ilk kurulumda açık mı gelsin, kapalı mı?
2. Asistan, sen "evet" dersen tercihlerini aklında tutabilsin mi (ör. "akşam çalışmayı seviyor"), yoksa hiç tutmasın mı?
3. Sorarak gelen bildirim günde en çok bir, haftada en çok üç: bu sınır doğru mu, daha mı az olsun?
4. Konuşmalı asistan yoğun bir günde yaklaşık 0,20 $ (ayda ~6 $) tutar: bu senin anahtarından uygun mu?

## Sources (official Claude docs, read 2026-11-29)

- Pricing, tool use system prompt tokens, cache multipliers: https://platform.claude.com/docs/en/about-claude/pricing
- Tool use overview (client tools, `tool_choice`, `disable_parallel_tool_use`): https://platform.claude.com/docs/en/agents-and-tools/tool-use/overview
- Handling tool calls, `is_error`, ordering of `tool_result`: https://platform.claude.com/docs/en/agents-and-tools/tool-use/handle-tool-calls
- Strict tool use (schema-valid inputs, valid tool names, all current models): https://platform.claude.com/docs/en/agents-and-tools/tool-use/strict-tool-use
- Prompt caching (512-token minimum on Haiku 5.5 / Sonnet 5.5, TTLs, render order, invalidation, 4 breakpoints): https://platform.claude.com/docs/en/build-with-claude/prompt-caching
- Model ids and forced `tool_choice` rejection on Sonnet 5.5: the claude-api reference bundled with Claude Code (cached 2026-11-03); confirm on the models page before building.
