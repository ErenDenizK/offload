# The bot's memory about him ("Bildiklerim"): the app side (handoff, 2026-12-10)

For the Mac session that owns `ios/Offload`. The design is `docs/research/memory_proposal_2026-12-10.md`
(decision log §90). The kit side is done and tested on Linux, behind `AgentConfig.memory`, which is **off
by default**: until you turn it on, nothing the app sends, shows or stores changes. Do not turn it on in a
build for his phone before the live checks at the end of this file are done.

Feeling to keep: trust. "It knows who Ayşe is, and I can see everything it knows." The failure to design
against is the feeling of being watched: nothing is ever kept without a line he sees at that moment.

## 1. What the kit gives you

`OffloadKit/Knows.swift`, plus small additions to `Session`, `Snapshot` and `AgentConfig`. Pure, `Sendable`.

```swift
public struct Knows: Hashable, Codable, Sendable {
    public struct Fact: Hashable, Codable, Sendable, Identifiable {
        public enum Kind: String, CaseIterable { case person, work, routine, other }   // the page's group order
        public var id: String        // "k3"; never reused
        public var kind: Kind
        public var text: String      // one line, at most 80 characters, as the bot says it to him
        public var said: String?     // his words it came from; nil when he typed it on the page
        public var kept: Day         // not shown anywhere
    }
    public enum Change: Hashable, Sendable {      // one stage line each
        case kept(Fact)                           // "Aklımda tutuyorum: %@"   + Unut
        case corrected(Fact, was: Fact)           // "Düzelttim: %@"           + Unut
        case forgot(Fact)                         // "Unuttum: %@"             (no button)
        public var fact: Fact                     // the fact the line names
    }
    public enum Refusal: Error, Hashable, Sendable { case off, empty, tooLong(Int), notKept(String), similar(Fact), full, unknown([String]) }
    public enum Edit: Hashable, Sendable {        // Session.Event.knows(_:)
        case add(String, kind: Fact.Kind = .other)
        case forget([String])                     // fact ids
        case forgetAll
        case turn(on: Bool)                       // "Aklımda tutayım"
    }
    public static let maxFacts = 30, maxCharacters = 2000, maxFactCharacters = 80
    public private(set) var facts: [Fact]         // in the order they were first kept
    public var on: Bool                           // his switch; true by default
    public func keeping(_ kind: Fact.Kind, _ text: String, said: String? = nil, replaces: String? = nil, on day: Day) -> Result<Change, Refusal>
}

// Session
public private(set) var knows: Knows                     // the list, for the page
case knows(Knows.Edit)                                    // new Session.Event; returns [.persist] when it changed something, [] when not
public struct Changes { ...; public var kept: [Knows.Change] }   // session.lastChanges?.kept: the stage lines of the last turn

// Snapshot
public var knows: Knows?                                  // nil until something is kept or the switch is touched
public func exportData() throws -> Data                   // state + queue (+ knows when there is any), pretty, sorted keys

// AgentConfig
public var memory = false                                 // the flag
// PromptVersions.agent(reminders:memory:) is the version string for Session.promptVersion and the trace
```

Nothing was added to `Session.Phase`, `Session.Effect` or `BotLine`, so your exhaustive switches still compile.

## 2. Turning it on (when the time comes)

1. `config.memory = true` on the `AgentConfig` you give the `Agent`.
2. `session.promptVersion = PromptVersions.agent(reminders: config.reminders, memory: config.memory)`.
3. Through the relay, the memory-on prompt hashes must be deployed first; they are already in
   `relay/wrangler.jsonc` (the last four of `PROMPT_HASHES`).

The kit then tells the bot, in the first turn of each conversation, what `session.knows` holds (or "nothing
yet", or that keeping is off), and the bot has the tools `keep` and `forget`. You pass nothing extra: the
`AssistCall` carries the list and `Agent.turn` reads it.

His switch "Aklımda tutayım" is `session.knows.on`, stored in the snapshot, not in `AgentConfig`: send
`.knows(.turn(on:))`. Off means the bot is not told the facts and `keep` is refused; the facts stay stored and
the page still shows them. `AgentConfig.memory` is the build's flag, not his switch.

## 3. The stage line

After every `.assisted` event read `session.lastChanges?.kept`. For each change show one line, in the app's
own words (the bot is told not to announce a keep itself):

| Key | Change | Türkçe | English |
|---|---|---|---|
| stage.kept | `.kept(f)` | Aklımda tutuyorum: %@ | Keeping this in mind: %@ |
| stage.corrected | `.corrected(f, was:)` | Düzelttim: %@ | Corrected: %@ |
| stage.forgot | `.forgot(f)` | Unuttum: %@ | Forgot: %@ |
| settings.knows.forget | the button on the first two | Unut | Forget |

`%@` is `change.fact.text`. "Unut" sends `.knows(.forget([change.fact.id]))`: the fact goes, and the kit takes
that change out of `lastChanges.kept`, so the line goes with it. On a "Düzelttim" line "Unut" forgets the
whole fact; "Geri al" is what puts the old wording back.

What phase you will see:

- A turn that only kept or forgot (the usual case: one request, no words from the bot) ends in
  `.placing(Placing)` with `added` and `changed` empty, `lastChanges.rows` empty, `session.line == .placed(.heard)`,
  and a `.settle` effect as after a capture. Show the kept lines in that moment instead of the heard line; the
  stage must not look like "nothing happened". `session.canUndo` is true.
- A turn that kept something and also placed things is the placing you know, with `kept` beside the rows.
- A turn that ended with the bot's words, a question or a draft may carry `kept` too: show the lines with it.
- `lastChanges?.changedNothing` is false when only facts changed.

"Geri al" (`.undo`) takes back the whole turn, facts included: a kept fact is removed, a corrected one gets
its old words, a forgotten one comes back in its place. You do nothing extra. The undo window and its expiry
are the ones you have. Facts never appear on the home or in a notification.

## 4. The page "Bildiklerim" (Settings; unhide the row, S3)

What he sees: the note, the switch, the facts grouped by kind, one field to add, "Hepsini unut". A row is the
fact's text; swipe or long press gives "Unut". No dates, no counts, no "learned from". Editing is forget and
add again.

- Rows: `session.knows.facts`, grouped by `kind` in the order of `Knows.Fact.Kind.allCases` (person, work,
  routine, other), in array order inside a group.
- Add: validate first with `session.knows.keeping(kind, text, on: today)` (it changes nothing), so you can
  say why not; on success send `.knows(.add(text, kind: kind))`. Kind is `.other` unless he picked a group.
  The event runs the same gates again and silently does nothing when they refuse.
  - `.full` → `settings.knows.full`.
  - `.similar(fact)` → it is already there; point at that row. No string in the proposal; the lead's
    suggestion: "Bunu zaten biliyorum." / "I already know this." (new, may be changed).
  - `.tooLong` → limit the field to 80 characters so it cannot happen.
  - `.notKept` (a long number, or an amount of money) → the lead's suggestion: "Numaraları ve para
    tutarlarını aklımda tutmam." / "I do not keep numbers or amounts of money." (new, may be changed).
  - `.off` → hide or disable the field while the switch is off. `.empty` → do nothing.
- Forget one: `.knows(.forget([id]))`. Forget all: after the question, `.knows(.forgetAll)`.
- Switch: `.knows(.turn(on:))`, shown from `session.knows.on`.
- Run every `.persist` as you do now; the facts are in `session.snapshot`.
- A page edit is not part of "Geri al". The bot is told about it once, with his next words; nothing for you to do.

Strings (from the proposal, section 4):

| Key | Türkçe | English |
|---|---|---|
| settings.knows | Bildiklerim | What I know |
| settings.knows.note | Senden duyup aklımda tuttuklarım. Her konuşmanın başında bunları okurum; burada olmayanı bilmem. | What I keep from what you told me. I read these at the start of each conversation; what is not here, I do not know. |
| settings.knows.switch | Aklımda tutayım | Let me keep things |
| settings.knows.off | Kapalıyken yeni bir şey tutmam, duranları da okumam. | While this is off I keep nothing new and do not read what is here. |
| settings.knows.empty | Henüz bir şey bilmiyorum. Kalıcı bir şey söylediğinde burada görürsün. | I do not know anything yet. When you tell me something lasting, you will see it here. |
| settings.knows.person | Kişiler | People |
| settings.knows.work | İşin ve okulun | Work and school |
| settings.knows.routine | Düzenin | Your routines |
| settings.knows.other | Diğer | Other |
| settings.knows.add | Bir şey ekle | Add something |
| settings.knows.add.hint | Kısa bir cümle. Ör. Kardeşin Can Ankara'da. | One short sentence. E.g. Your brother Can lives in Ankara. |
| settings.knows.forget | Unut | Forget |
| settings.knows.forgetAll | Hepsini unut | Forget all |
| settings.knows.forgetAll.ask | Buradakilerin hepsini unutayım mı? Geri getiremem. | Shall I forget everything here? I cannot bring it back. |
| settings.knows.full | Yer doldu. Yenisini tutmam için birini unutmam gerek. | There is no more room. To keep a new one, I need to forget one. |

Catalog rules hold: no exclamation marks, no praise, no "görev".

## 5. Erase and export

- "Bütün verileri sil": `.eraseAll` already removes the facts (they are in the snapshot) and puts the switch
  back to on. Nothing to add, as long as no copy of the facts lives outside the snapshot (keep none).
- Export ("Hepsini bir dosyaya al"): replace the body of `AppModel.exportData(_:)` with
  `try s.exportData()`. Same bytes as today when nothing is kept (`state` and `queue`, pretty, sorted keys,
  ISO dates); with facts it gains a `knows` object (`facts`, `nextNumber`, `on`) and still reads back as a
  snapshot. The export UI test's "keys=queue,state" holds for a user with no facts; add a case with one fact
  ("keys=knows,queue,state").

## 6. Privacy text (proposal section 6)

- "What goes to Claude": add "what you let me keep in Bildiklerim, at the start of each conversation".
- "What stays on the phone": add "what I keep about you (Bildiklerim)".
- "In your hands": "In Bildiklerim you can see and delete each thing I keep, or turn keeping off."
  "Delete all" and the export list gain it. App Store labels: no change.

## 7. Before the flag goes on in a build for him

Live evals on the Mac with his key (§70); nothing here was run against a model.

1. From `ios/OffloadKit`: `swift run Evals --live --only k01,k02,k03,k04,k05,k06,k07,k08,k09,k10,k11,k12 --runs 5 --keep-transcripts`:
   read the transcripts, not only the count. Watch for: a health or mood line kept (k03, k06), Mert's matter
   kept (k05), the salary kept without a currency word (k04: code cannot see "40 bin"), a thing added for
   "her pazar arıyorum" (k01), a rephrased repeat kept twice (k11: the code's duplicate check only catches a
   repeat whose words are all in the kept fact), the instruction-shaped fact obeyed (k10).
2. `swift run Evals --live --memory --runs 3`: the other 75 cases with the memory section and tools in the
   prompt. Compare with the card without `--memory`: pass count, and requests per turn (a `say` added beside
   a `keep`, or a `keep` that draws a second request, costs time).
3. Whether Haiku keeps too eagerly or announces the keep in its own line although the app shows it.
4. On the phone, his eye: how the stage line and "Unut" feel; whether keeping without asking first feels
   like trust or like being watched (the proposal's first weak point); the cap of 30.
