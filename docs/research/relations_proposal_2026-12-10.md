# Things said in order ("relations"): one proposal

2026-12-10. Built with this text, behind `AgentConfig.relations` (off). Sources: DL §57 (only ordered things are linked; joined blocks; the model is `after` only), T66 #2 and D70 #18 in the ledger, `sketches/relations/` (variant a chosen by the lead; his eye judges later), the memory work as the pattern (§90). Nothing in §57 is reopened here.

**The answer in one line.** One optional field on the later thing, `after: ThingID?`, set by the bot only when he says the order, through an `after` field on the tools it already has (`add`, `edit`); it orders and joins, and does nothing else: no day, no lock, no state.

Feeling it serves: being understood. "I said this, then that, and that is how it sits." The failure to design against is a to-do app's dependency: a thing that looks stuck behind another.

## 1. What counts as said in order

Counts (he says the order himself):
- "önce çamaşırı asacağım, sonra markete gideceğim"
- "çamaşırı astıktan sonra kargoyu alacağım", "rapor bitince hocaya göndereceğim", "ardından", "peşine"
- turned around: "markete gitmeden önce eczaneye uğrayacağım" (the thing named second comes first)

Does not count:
- Two things in one breath: "markete gideceğim, bir de annemi arayacağım". The order of speaking is not an order of doing.
- A time of day or a fixed entry: "dersten sonra", "toplantıdan sonra", "işten sonra", "öğleden sonra". Those say when, and a fixed entry has its clock time. Order links plain things only (works included); a fixed entry on either side is refused with a reason.
- Anything the bot could work out from habit or sense ("laundry before hanging it"). Never inferred.
- A list (market items) is a group, steps are a work. Both exist; no link is added for them.

## 2. What `after` means

- **Order only.** "B.after = A" says B comes after A. It sets no day, moves nothing, and holds nothing back: B can be closed, moved or dropped before A. Nothing in the app is ever disabled by it.
- **One later thing per thing.** A run is a line, because the picture is a stack. If A already has B after it and he says "A'dan sonra C", C goes to the end of the run (after B). This also means a new link changes only the record of the thing being placed, never a thing he did not name.
- **Days.** A day he said belongs to the thing he said it about. A thing in a run with a day of its own keeps it, whatever the others do.
- **A thing in a run with no place of its own** (no day, no time, no deadline, no measure) is shown with its run: with the nearest thing before it that has a place, else the nearest after it. So "çamaşırı astıktan sonra markete gidicem", with the laundry on today, shows the market under the laundry on today, and it follows when the laundry moves to tomorrow. Nothing is stored for this: the market still has no day. If the whole run has no place, all of it waits together in Bekleyenler.
  - Why not copy the earlier thing's day: that invents a day he did not say, and the copy goes stale the moment the first thing moves.
  - Why not leave it in Bekleyenler: then the commonest sentence shows nothing joined, and the feature is invisible.
- **Display order.** In any one list a run sits where its first listed thing sits, each later thing straight below the one it comes after. A run split over two days shows as two pieces; each piece's open end is marked (section 6).

## 3. When the earlier thing is done, dropped, moved or gone

The stored link is never rewritten when something else changes. It is read through one function that skips what is closed:

- **Done or dropped.** The closed thing is skipped: A → B → C with B done reads A → C. The run survives a removed middle. If the first thing closes, the next is first. Closing changes one record only, so it never needs his yes.
- **Reopened** ("Geri aç"). The thing is back in its place in the run, because nothing was rewritten.
- **Moved.** Only the moved thing changes. Things behind it with no place of their own come along (section 2); things with their own day stay.
- **Gone.** Things are only ever removed by an undo of the turn that added them. The undo hands what came after the removed thing to the thing it came after, so no stored `after` names a missing thing.
- **No loops.** Setting B after A is refused when A already comes after B, straight or through others (also through closed ones). A thing after itself is refused.
- **Files.** On load, an `after` that names no thing, the thing itself or a fixed entry is cleared, and a loop loses one link. Reading is safe on any data anyway: every walk stops at a thing it has seen.
- A reopened thing can leave two things after the same one (B reopened while C was put after A). Nothing breaks: they show as one run in capture order. The reducer never makes this itself.

## 4. What the bot does on its own, and what it must not

- **On its own, at once:** set, change or clear the order he said, as part of the `add` or `edit` it is already making. No draft, no extra line. He can undo the turn with one tap; the link is part of the thing, so undo covers it.
- **Never:** an order he did not say. Not even as a proposal in this version: a proposed order is a decision pushed at him while he is unloading.
- **Inside a draft:** a plan he asked for ("haftayı düzenle") may carry `after` on its changes like any other field; he sees it and says yes.
- **Words.** A thing in a run "comes after" ("çamaşırdan sonra market"). Never blocked, stuck, late, waiting on; never "finish X first".

**Why a field and not a `link` tool.** Order is a fact about a thing, said in the same breath as the thing. A field costs no extra call. For two new things in one sentence the model cannot know the first one's id yet, so `after` may be the exact title of an open thing; the kit turns it into the id. That keeps "önce X, sonra Y" at one request (two calls), where a `link` tool needs the ids first (a second request) or three to five calls. `edit` already means "null clears", which is the unlink. A draft and the undo need nothing new.

## 5. Stored data

- `Thing.after` is optional and written only when set. A file from before has no key and loads as it always did; a file with no order is byte for byte what it was. No format version bump.
- It lives in `OffloadState`, so the snapshot, "Bütün verileri sil" and the export carry it with no extra code. An older app reading a newer file ignores the key.
- With the flag off, links already stored stay stored and the home still orders them; the bot is not shown them.

## 6. What the app draws (variant a), and the open question

The core gives, for any list of things, rows in display order with four booleans: joins above, joins below, earlier thing elsewhere, later thing elsewhere. Variant a: joined rows stack with the hairline gap and their touching corners lose their roundness; an end whose run continues on another day carries the one flat corner. No line, arrow, number or "after X" text. Details: `ios/handoff_relations_app_side.md`.

**Should a thing waiting behind another look different from an undated thing? Decided: no new look, and the run changes no row's look at all.** A row keeps the form it has today for what it is: a thing with a day or time looks like one, a thing without looks quiet (undated). Reasons:
1. The app locks nothing, so "waiting behind" is not a state. A third look would be a state he has to learn, and the nearest reading of it is "blocked".
2. The quiet look means one thing today: no day of its own. A later thing he gave no day really has none, so quiet is true for it; what sets it apart from the loose undated things is where it sits, joined under its run on that day instead of in Bekleyenler. A later thing he did give a day is not quiet, because that would be false.
3. No new tokens, no new goldens; the corners carry the meaning, as §57 says.
This differs from the sketch in one case: there every later row is quiet, here only those without a day. The sketch's worry (a full run of five weighs on today) is real; the answer to that is variant c's fold for long runs, later, not a second meaning for quiet.

## 7. Built, and not

Built in the packages (flag off): the field and its rules in the core with tests; the `after` field on `add` and `edit`, the prompt section and its version in files of their own (the default prompt and its relay hashes are unchanged; eight more hashes published), the bot's view (`after` on each thing, and why a thing without a day is on today), `--relations` and eight scripted eval cases (o01 to o08; the r ids were taken by the reminder cases).

Not built: anything in `ios/Offload`; reordering by hand; folding long runs; a run between new things inside one draft (their ids do not exist yet).

## The three weakest points

1. **A thing behind a work** ("rapor bitince hocaya mail") with no day of its own shows under the work's share on every day the work has one. True to the rule, but it reads as "after today's share", not "after the whole work". His eye decides; the alternative is to leave such a thing in Bekleyenler.
2. **"After A" lands after B** when A already has B behind it. Right for a line, but he may have meant "between". The tool result tells the bot where it went; no evals measure whether the bot's line says so.
3. **The pop menu** does not know about runs: a thing shown on today through its run offers "Bugüne al" (it gives it today as its own day) and no "Bugün değil". Harmless, but odd; listed in the handoff.

Nothing here was run against a model. No question for Eren: the variant and the look are judged on the phone.
