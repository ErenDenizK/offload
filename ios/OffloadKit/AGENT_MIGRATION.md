# Kit change: one agent with tools that act

For the Mac session. Decision log §54; design (c) of `docs/research/ai_architecture_review.md`.
The app does not compile against this kit until the changes under "What the app must change" are made.

## What it is now

Every utterance goes to one agent (`Agent`, a Messages API tool loop). Its tools act on a working copy of his
things through the core's reducer and return what happened: applied (id, title, where it sits), `needs_consent`
with a draft id, or a typed error with a plain reason and close matches. The turn ends with `say`, `ask` or
`propose` (or plain text). The Session then applies what the turn did to the real state as one step under the
held id (`held-N`): idempotent, and undone by one "Geri al".

## Removed

| Removed | Use instead |
|---|---|
| `Interpreter`, `InterpretResult`, `Understanding`, `Understanding.Route` | `Agent`, `AssistResult` |
| `Assistant` and `Assistant.turn(_:words:state:now:key:)` | `Agent.turn(_ call: Session.AssistCall, key:)` |
| `Session.Effect.interpret(Call)`, `Session.Event.interpreted`, `Session.Call`, `Session.inFlight` | only `.assist(AssistCall)` and `.assisted(token:_:)` remain |
| `Session.Phase.dateQuestion`, `Session.Event.pickDate`, `Session.DateAsk` | a date with two readings is now the agent's own question: `.assistant(AssistantTurn)` with ready answers |
| `Session.Proposal.Source.gate` | a change that needs his yes arrives as `.assistant(line:)` with the agent's own line |
| `Session.fastPricing`, `Session.assistantPricing` | `Session.pricing` |
| `Session.continuitySeconds`, the 120 s window, the repair call, the route field | nothing: one agent hears everything |
| `ModelConfig.fast`, `ModelConfig.assistant` | `ModelConfig.agent`; `ModelConfig.testing` (Sonnet 5.5, default) and `ModelConfig.haiku` |
| `InterpreterConfig.structured`, `.model`, `.maxTokens`, `.effort` | `AgentConfig.models.agent`; `InterpreterConfig` stays as a typealias of `AgentConfig` |
| `Prompt.system`, `Prompt.userMessage`, `Prompt.things`, `OperationsSchema`, `FastSchema` | `Agent.system(_:)`, `Agent.tools`, `AgentView.render` |
| `PromptVersions.fast`, `PromptVersions.assistant` | `PromptVersions.agent` |
| `AssistantView` | `AgentView` (`render` returns lines; no id set) |
| `TurnEnd.apply`, `TurnEnd.undo`; `Conversation.maxRequests`, `maxSimulations`, `knownIDs` | `apply` and `undo` are tools inside a turn; the step limit is `AgentConfig.maxRounds` (8) |
| `Voice.maxSentences`; a `nil` line as "show the template" | a line that breaks the voice goes back to the agent to be rewritten; `Voice.problem(_:)` says why |
| Kit `CannedTransport`, the old `EvalRunner` API, `Evals/cases.jsonl` format | `ScriptedTransport`, the new `EvalRunner` (README) |
| Prompt files `fast_system.txt`, `assistant_system.txt`, `assistant_tools.json` | `agent_system.txt`, `agent_tools.json` |

## Added

- `Agent(transport:config:)`: `turn(_:key:)`, `check(key:)` (the "Sına" call), `replay(_:key:)`.
- `Agent.developerLog: (@Sendable (DeveloperLogEntry) -> Void)?`: off unless set. Called once per request with the
  full request body and response body as text, the status, the transport error and the latency. Headers are never
  passed, so the key cannot be logged.
- `Agent.turnLog: (@Sendable (TurnBundle) -> Void)?`: off unless set. Called once per turn (also a failed one) with a
  self-contained, `Codable` bundle: start state, his words, the conversation as sent, every request and response,
  every tool call with its result, what was applied, the end state, model, effort, prompt version, tokens.
  `swift run Evals --replay bundle.json --model haiku` runs it again on another model. Both logs hold his words and
  things in full: developer mode only, on the device, never in the repo. A turn that used `undo` or `apply` does not
  replay faithfully.
- `Session.init(_ snapshot:usage:trace:)`: `usage` and `trace`, when given, replace the snapshot's own. `Session.usage`
  and `Session.trace` are readable after every `.persist`. See "Usage meter and trace" below.
- `Session.lastChanges: Session.Changes?`: every thing the last turn, tap or accepted draft changed, one `EffectRow`
  per thing (`added`, `closed`, `dropped`, `reopened`, `when(from:to:)`, `deadline(from:to:)`, `shares`, `edited`),
  with `undid` and `changedNothing`. nil before the first one and after an undo. Show each row; do not rely on the
  consent check alone to protect him from a change to the wrong thing.
- `Session.AssistCall.undo` and `.utterance`; `AssistResult.applied`, `.undid`, `.toolErrors`, `.tools`.
- `TraceRecord.tools`, `.model`, `.effort` (optional; the model id and effort of each turn); `TraceRecord.route` is now `"agent"` (or `"offer"`); `Call.path` is `"agent"`.
  `TraceReport.assistantShare` and `DayRow.toAssistant` keep their names and now count turns that changed nothing.
  Rejection codes are the tool error codes (`unknown_id`, `similar_exists`, `not_on_today`, `bad_input`, `voice`, ...).
- `Simulator.rows(from:to:today:)`; `Similar` (titles that may be the same thing); `AgentConfig.maxRounds`.

## What the app must change

1. `AppModel`: one `Agent` instead of `interpreter` and `assistant`. Delete the `.interpret` effect case. The
   `.assist` case becomes `let result = await agent.turn(call, key: key); send(.assisted(token: call.token, result))`.
   The key check is `agent.check(key:)`. `session.assistantPricing = ...` becomes
   `session.pricing = config.models.agent.pricing`.
2. `StageView`: delete the `.dateQuestion` case (two places) and `Words.dateQuestion`; delete `case .gate` in
   `proposalLine`. `.unclear` now always has `question == nil` and no choices: it is the last resort only (the turn
   changed nothing and had no words to show). `AssistantTurn.text` and `Source.assistant(line:)` are never nil now;
   the types are unchanged, so the fallback strings still compile and are no longer reached.
3. `Placing.caught` now comes from the tools' optional `span` field. The agent is asked to send it but may leave it
   out: `caught` can be empty or shorter than `added + changed`. `Placing.changed` has no duplicates.
4. A turn that both changes things and ends with a question or a draft shows the question or the card (no placing
   tour); `session.line` then carries the code's summary and `lastChanges` the rows. Consider showing them.
5. Debug `CannedTransport` (`-cannedAI`): the answer must be a Messages API response whose content is tool calls
   (`add`, `say`, ...) or plain text. A plain text answer ends the turn as the agent's reply and changes nothing.
6. Developer mode: set `agent.developerLog` and/or `agent.turnLog` and write what they deliver to a ring file on the
   device. `RecordingTransport` can stay as it is.
7. `SnapshotStore.erase()` now removes only the store's own file and its `snapshot-unreadable-*.json` copies, not the
   folder. If the app relied on the folder going away, delete its other files itself.
8. `Evidence` and the Settings trace rows read `route`, `ops`, `rejections`, `calls`: they still exist; add `tools`
   if useful.

## Usage meter and trace across updates and sample days

`Snapshot` has the same fields as before; nothing was renamed or removed, new trace fields are optional. A snapshot
written by the two-path kit loads without loss (test `aSnapshotFromBeforeTheAgentStillLoads`, fixture
`Tests/OffloadKitTests/Fixtures/snapshot_pre_agent.json`).

To keep the meter and the trace in a file of their own:

    var session = Session(snapshot, usage: meter.usage, trace: meter.trace)   // every Session, sample days included
    // on every .persist effect:
    meter.usage = session.usage; meter.trace = session.trace; save(meter)

`UsageLog` and `TraceLog` are `Codable`. The snapshot still carries its own copies (`session.snapshot`), so an app
that does nothing keeps working. `.eraseAll` resets the Session's own meter and trace; whether the meter file is
erased with it is the app's choice.

## Conversation memory

The agent's turn history (`Session.conversation`) is deliberately not persisted. It lives for one talk: it ends
after 10 silent minutes, at midnight, or after 16 turns (never in the middle of an open question). After a restart
a new conversation starts with a fresh view; nothing is replayed. Words still in the queue run again as a turn of
their own, and a turn that was already applied (`held-N` in `state.appliedUtterances`) is never run or applied a
second time. An open question or draft is lost with a restart: he says it again. Persisting the history would
mean storing his words and tool results in the snapshot; that is a privacy and size decision left open.

## Behaviour to know

- Failure of any request in a turn applies nothing and leaves the conversation as it was; held words run again from
  the start. Status and error type map to the same calm states as before (`InterpretFailure`, unchanged).
- Past 8 requests the agent gets one last request with `tool_choice: none` to say where things stand.
- Timeout stays 90 s per request. Usage is recorded once per request and summed per turn in the trace.
