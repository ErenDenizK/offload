# Placing without a request: the app side (handoff, 2026-12-12)

For the Mac session that owns `ios/Offload`. For the first run's beats 7 and 9 (decision log §100,
`docs/research/onboarding_script_2026-12-12.md`). Kit side done and tested on Linux (`ReadyTests.swift`).
Feeling to keep: he taps one small thing and sees it carried to its place, with no wait and nothing asked of him.

## 1. The event

```swift
extension Session {
    public struct ReadyThing: Hashable, Sendable {
        public enum On: Hashable, Sendable {
            case noDay                                  // waits, as an add with no day
            case day(Int, hour: Int, minute: Int)       // days after the event's date: 0 today, 1 tomorrow
        }
        public var title: String, kind: Kind, area: Area?, on: On
        public init(_ title: String, kind: Kind = .thing, area: Area? = nil, on: On = .noDay)
    }
}
case placeReady(id: String, [Session.ReadyThing], say: String?)        // Session.Event
```

`session.handle(.placeReady(...), at: Date())` needs no key, no transport and no network. It builds the
same `Op(.add(NewThing))` the `add` tool builds and applies it through `Reducer.reduce`, as a turn does.
`kind` stays `.thing` for all four options (`.fixed` is a class that passes and is never ticked).

## 2. The four options

```swift
let late = Now(date, calendar: session.calendar).time > ClockTime(hour: 18, minute: 30)!   // fixed when beat 7 opens
let mum = Session.ReadyThing("Akşam 7'de annemi ara", area: .social, on: .day(late ? 1 : 0, hour: 19, minute: 0))
let friend = Session.ReadyThing("Yarın öğlen bir arkadaşına yaz", area: .social, on: .day(1, hour: 12, minute: 0))
let walk = Session.ReadyThing("Bir ara yürüyüşe çık", area: .myself)
let photos = Session.ReadyThing("Bir ara fotoğrafları yedekle")
```

```swift
session.calendar = .offload(in: .current)                                // as before every event
let effects = session.handle(.placeReady(id: "first-run-7", [mum], say: line7b), at: Date())
run(effects)                                                             // [.persist, .settle(token:after: 2.6)]
// beat 9, later, with another id:
run(session.handle(.placeReady(id: "first-run-9", [walk], say: line9b), at: Date()))
```

The areas are a guess (nil is what an add with no area gets). Titles and lines are the app's own strings.

## 3. What the app reads afterwards (all as after a spoken turn that added)

- Effects: exactly `[.persist, .settle(token:, after: Session.placingSeconds)]`; send `.settled` as usual.
- `session.phase == .placing(p)`: `p.added` holds the new ids in the order given (the tour flies to
  these and glows them); `p.changed` and `p.caught` are empty (nothing was said, so nothing lights).
- `session.lastChanges`: `utterance == "ready-<id>"`, one `.added` row per thing, in order.
- `session.line`: `.said(say)`, or **nil when `say` is nil**. The kit never puts `.placed(.addedOne)`
  ("Ekledim.") here, so `session.line.map(Words.bot)` gives no line; a spoken turn with no line of its
  own gives `.placed(...)` instead. That is how the two are told apart.
- Undo: `session.canUndo` is true; `.undo` removes every thing of the event as one step, returns
  `[.persist]`, sets `line = .undone` and the phase to idle, exactly as after a spoken turn. The same
  window applies (`undoExpiresAt`).
- Reminders: nothing special. `ReminderPlan.plan(session.state, ...)` after the `.persist` gives the
  timed thing its reminder at its hour, as for a spoken one; a thing with no day gets none.

## 4. When nothing happens (no effects, nothing changed)

- The session is not idle (listening, thinking, placing, a card or an answer on the stage).
- The same `id` was already applied: a second delivery places nothing. The id lives in
  `state.appliedUtterances` as `"ready-<id>"`, so this holds after a relaunch too. An `.undo` frees the
  id again, like a turn's; "erase everything" frees all.
- The list is empty, or one thing cannot be placed (empty title, hour 25, a negative day): none is.

So: check for empty effects, and do not advance the first run on them.

## 5. What it leaves out, and what the app must not do

No `.assist` effect, no conversation (the next real turn's messages do not hold it; the model sees the
thing in its view like any other), no line in `session.log`, no trace record, no usage, no `source`
words on the thing, no memory or relations change.

- Do not send `.startListening` / `.finish` with a made-up sentence, and do not call `Agent` for these.
- Do not pass `say: ""` for "no line": pass nil.
- Do not reuse an id for a different choice; use one id per beat. A double tap is safe (not idle, then a replay).
- `StageView` reads heard rows only for `utterance.hasPrefix("held-")`: keep it so, nothing was heard.
- `AppModel` advances the first run on `.placing` today: beat 7's placing must not end the first run.
- No praise after the placing, no exclamation marks in `say`.
