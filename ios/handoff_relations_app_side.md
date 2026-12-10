# Things said in order ("relations"): the app side (handoff, 2026-12-10)

For the Mac session that owns `ios/Offload`. The design is `docs/research/relations_proposal_2026-12-10.md`
(decision log §93, on top of §57). The package side is done and tested on Linux, behind `AgentConfig.relations`,
which is **off by default**. Until you turn it on, nothing the app sends changes, and since nothing can set an
order, nothing it shows or stores changes either. ROUTE row 20 stays "not in the finished version": build this when
the lead asks, not before.

Feeling to keep: being understood. "I said this, then that, and that is how it sits." The failure to design against
is a dependency chart: nothing here is ever locked, dimmed as "not yet", or called blocked, late or waiting on.

## 1. What the packages give you

One stored field, and a small reader in the core (`OffloadCore/Order.swift`). Pure, `Sendable`.

```swift
// Thing (in session.state.things; optional, absent in old files)
public var after: ThingID?          // the thing he said this one comes after. Do not read it directly:
                                    // it may name a thing that is closed. Use Order.

public enum Order {
    static func earlier(of: Thing, in: OffloadState) -> Thing?     // the open thing it comes after (closed ones skipped)
    static func later(of: Thing, in: OffloadState) -> [Thing]      // the open things straight after it (normally one)
    static func hasPlace(_: Thing) -> Bool                         // a day, time, deadline or measure of its own
    static func carrier(of: Thing, in: OffloadState) -> Thing?     // for a thing with no place: the thing of its run it is shown with
    static func rows(_ things: [Thing], in: OffloadState) -> [Row] // one list, runs brought together
    struct Row { thing; joinsAbove; joinsBelow; earlierElsewhere; laterElsewhere }
}

// AgentConfig
public var relations = false
// PromptVersions.agent(reminders:memory:relations:)   the version string for Session.promptVersion
// (the two-argument call you use today still compiles and means relations off)
```

Two core views changed what they return, only for things in a run (so not at all until the flag has been on):

- `DayView.things(_:on:today:)` also returns a thing with no place of its own whose run has a thing on that day
  ("çamaşırı astıktan sonra markete gidicem": the market is in today's things while the laundry is). The day's
  weight and count include it.
- `Views.waiting(_:)` no longer returns such a thing. A run in which nothing has a place still waits, all of it.

Nothing was added to `Session.Phase`, `Session.Effect`, `BotLine`, `Action` or `MarkState`. `OpError` has one new
case (`afterItself`); the app does not switch over it. `Thing.init`, `NewThing.init` and `ThingPatch.init` gained
a last parameter with a default.

## 2. The developer switch

Copy the memory switch (`AppModel.memoryFlag`, `setMemoryFlag`, the row on the Geliştirici page):

1. `static let relationsKey = "debug.relations"`; `relationsFlag`: **off by default, also in debug builds**, on
   with the switch or the launch argument `-relations` (for UI tests); always off in release.
2. `config.relations = Self.relationsFlag` where the `AgentConfig` is made.
3. Every place that sets `session.promptVersion` must pass all three flags:
   `PromptVersions.agent(reminders: ..., memory: ..., relations: agent.config.relations)`. Today that is
   `applyRemindersFlag`, `setMemoryFlag` and the line after the config is made.
4. Through the relay, the relations-on prompt hashes must be deployed first. They are in `relay/wrangler.jsonc`
   (the last eight of `PROMPT_HASHES`); with his own key nothing is needed.

The switch governs the bot (prompt section, the `after` field, what it reads) and the drawing below. With it off,
do not call `Order.rows`: rows are drawn as today. Links that are already stored stay stored.

## 3. Drawing, variant a (stacked, hairline gap)

The rule, from the sketch (`sketches/relations/index.html`, "Kurallar"): things of one run on the same day sit one
under the other; the gap between them is the hairline (2 pt in the sketch); the corners that touch lose their
roundness (5 pt in the sketch; the outer corners keep the row's radius, 18 pt); nothing else is drawn. No line, no
arrow, no number, no "X'ten sonra" text.

1. For each list of rows you draw (today's rows, an open stack's rows, the waiting stack, a later day's stack),
   take the `Thing`s in the order you draw them now and pass them through `Order.rows(things, in: state)`. Draw
   in the order it returns. A list with no run comes back unchanged with every flag false.
2. Per row, by neighbour:
   - `joinsAbove`: top corners use the joined radius, and the gap above is the hairline gap.
   - `joinsBelow`: bottom corners use the joined radius.
   - `laterElsewhere` (the run goes on on another day): the bottom leading corner alone uses the joined radius.
   - `earlierElsewhere` (the run started on another day): the top leading corner alone uses the joined radius.
3. Today's home draws plain things in two places: `today` rows and `picks` (picked for today, quiet, after the
   stacks). A run must not be split between them. Build one list for the run's sake: the things of `today` rows
   and of `picks` together, through `Order.rows`; a row with `joinsAbove` is drawn in the block of the run's first
   row, wherever that row is drawn, and is left out of the other place. Rows that join nothing stay where they are.
4. A thing in a group stays in its group's stack; apply `Order.rows` to the stack's items (the sketch shows a run
   inside "Ev"). A run that leaves its container shows the `...Elsewhere` corner there. Do not pull a thing out of
   a group or a work to join it.
5. **A row's look does not change because it is in a run** (proposal section 6). Keep `HomeData.row`'s form as it
   is: a thing with a time, part or deadline is open, a thing without is quiet. Do not make later rows quiet
   because they are later, and add no new form.
6. The pinned work: if today's share of a work is first in a run, the things after it are drawn under the share
   row (the sketch's "Dönem projesi: bugünkü pay zincirin ilki"). If that is awkward with the pinned band, leave
   the work unjoined and tell the lead; it is the proposal's first weak point anyway.
7. The two numbers (joined radius 5, join gap 2) are the sketch's and are not in the tokens. `design/` is the
   lead's: ask for two tokens, do not hard-code them in a view.

Motion, with the springs rows already have (nothing bends toward the viewer, §58):
- The first thing closes: it leaves as a closed row does; the next row's top corners round and it moves up.
- A thing is added to a run: it lands under the last row; the touching corners flatten as it arrives.
- A run's first thing moves to another day: the whole block leaves together.

Accessibility: the corners are the only cue, so a joined row needs words for VoiceOver. Lead's suggestion for the
row's accessibility value (new strings, may be changed): `row.a11y.after` "Şundan sonra: %@" / "After: %@", with
the title of `Order.earlier(of:in:)`. Nothing visible.

## 4. What stays as it is

- Marks, taps, the pop and its menu work on every row of a run. Nothing is disabled for a later row.
- "Geri al" takes a turn's links back with the rest of the turn. Erase removes them (they are in the state). The
  export carries `after` inside each thing; the export UI test's key list does not change.
- Known rough edge, not to fix now: a row that is on today only through its run has no day of its own, so its pop
  says "Tarihi yok, ben tutuyorum." and offers "Bugüne al" (which gives it today as its own day) and no "Bugün
  değil". Tell the lead how it feels on the phone.
- Reminders, asks and the widget do not read the order.

## 5. UI tests to write (fake things only, canned turns, `-relations`)

1. **Joined on today.** Start with "Çamaşırları as" picked for today. Canned turn: `add` "Markete git" with
   `after` the laundry's id. Both rows are on today, the market directly under the laundry; the laundry row reports
   joined-below and the market joined-above (expose the four flags in the row's accessibility identifier or value,
   e.g. `order=below`); the waiting stack does not hold the market.
2. **Two new things in one turn.** Canned turn: `add` "Bankaya git", `add` "Kargoyu al" with `after` "Bankaya git"
   (the title). Both are in the waiting stack, adjacent, joined.
3. **The first closes.** From test 1, tick the laundry: the market row is no longer joined, and it is in the
   waiting stack (it has no day and nothing to ride with).
4. **The first moves.** From test 1, pop on the laundry, "Bugün değil", "Yarına": both leave today; tomorrow's
   stack holds both, the market under the laundry.
5. **Two days.** A run with the first thing today and the second picked for tomorrow: today's row reports
   later-elsewhere, tomorrow's first row earlier-elsewhere; neither is joined on today.
6. **Geri al.** After the turn of test 1, "Geri al": the market is gone and the laundry row joins nothing.
7. **Off.** Without `-relations`, a state file that holds a link draws no joined corner, and the request body
   holds no `"after"` (the developer log).
8. **A row's look.** In test 1 the market row is quiet (no day) and the laundry row is as it was before the turn;
   a later thing with a time is drawn open, not quiet.

## 6. Before the flag goes on in a build for him

Nothing here was run against a model. On the Mac, with his key (§70), from `ios/OffloadKit`:

1. `swift run Evals --live --only o01,o02,o03,o04,o05,o06,o07,o08 --runs 5 --keep-transcripts`. Read the
   transcripts. Watch for: the later thing given the earlier thing's day (o01, o02); an order set for "bir de"
   (o03) or for "dersten sonra" (o04); the wrong way round on "-meden önce" (o05); a second request because the
   title in `after` was not exact (o01, o05: look at requests per turn); a line that says "önce şunu bitir" or
   that something waits on another.
2. `swift run Evals --live --relations --runs 3`: the other cases with the order section and field in the prompt.
   Compare pass count and requests per turn with the card without `--relations`. Watch for orders set where none
   was said, above all in the capture cases with two things in one sentence.
3. On the phone, his eye: variant a itself; whether a later row without a day reads as part of the run or as a
   loose undated thing; a run of four or five on a full day; a thing behind a work.
