import Foundation
import OffloadCore

/// The operation schema sent as the structured-output format. A copy of
/// `ios/OffloadCore/Schema/operations.schema.json`; a test keeps the two equal.
public enum OperationsSchema {
    public static let text = #"""
{
  "$schema": "https://json-schema.org/draft/2020-12/schema",
  "$id": "offload/operations.schema.json",
  "title": "Offload operations",
  "description": "One answer per utterance. Flat on purpose: structured outputs do not take oneOf, so the per-op rules (which fields each op allows or needs) are enforced by OffloadCore's decoder, which rejects anything else with a typed error. Dates are copied from the date table in the prompt; the model never does calendar math.",
  "type": "object",
  "additionalProperties": false,
  "required": ["ops"],
  "properties": {
    "ops": {
      "type": "array",
      "items": {
        "type": "object",
        "additionalProperties": false,
        "required": ["op"],
        "properties": {
          "op": {
            "type": "string",
            "enum": ["add", "edit", "close", "close_part", "not_today", "move", "drop", "restore", "close_work", "say", "unclear"],
            "description": "add: a new thing or fixed entry. edit: change fields of id. close: the mark (a small thing, or today's share of a work). close_part: effort said for today (daha az yaptım, biraz daha yaptım, bir saat baktım). not_today: bugün değil, the app picks where it goes. move: to a chosen day. drop: bırak. restore: geri aç. close_work: hepsi bitti. say: the bot's one line, at most once. unclear: anlamadım, or a question with choices, at most once."
          },
          "span": { "type": "string", "description": "All ops but say: the exact words this op came from." },
          "id": { "type": "string", "description": "edit, close, close_part, not_today, move, drop, restore, close_work: an id from the things sent." },
          "title": { "type": "string", "description": "add (required), edit. Short Turkish noun phrase or verb stem." },
          "kind": { "type": "string", "enum": ["thing", "fixed"], "description": "add. fixed = held by the world at a time (class, appointment, meeting); it passes, is never ticked. Default thing." },
          "area": { "type": "string", "enum": ["school", "official", "home", "work", "myself", "social"], "description": "add, edit." },
          "group": { "type": ["string", "null"], "description": "add, edit (null clears). A short group by meaning such as Alışveriş." },
          "day": { "type": "string", "format": "date", "description": "add, move. The day it is done or happens, copied from the table; not a deadline. Sent together with when_said." },
          "time": { "type": "string", "description": "add, move. HH:MM. With day, or with weekly." },
          "part": { "type": "string", "enum": ["morning", "noon", "afternoon", "evening", "night"], "description": "add, move. A vague part of the day (sabah, öğlen, öğleden sonra, akşam, gece); needs day, never with time." },
          "weekly": { "type": "string", "enum": ["mon", "tue", "wed", "thu", "fri", "sat", "sun"], "description": "add, kind fixed only, with time: repeats every week." },
          "minutes": { "type": ["integer", "null"], "description": "add, edit (null clears). Length of a timed entry; leave out if not said." },
          "deadline": { "type": ["string", "null"], "format": "date", "description": "add, edit (null clears). ...'e kadar, teslim." },
          "deadline_time": { "type": ["string", "null"], "description": "add, edit; only together with deadline." },
          "when_said": { "type": "string", "description": "add, move. Always sent with every day or time: the user's own words, verbatim, any mix of Turkish and English (haftaya salı, Friday 5 pm, akşam 7'de). Always send day/time/part as well, copied from the table: code reads the words and its reading wins; your value is used when the words are in no table." },
          "deadline_said": { "type": "string", "description": "add, edit. Always sent with every deadline: the user's own words, verbatim (cumaya kadar, by Friday 5 pm). Always send deadline/deadline_time as well; same rule as when_said." },
          "note": { "type": ["string", "null"], "description": "add, edit (null clears). Details that are not the title." },
          "hours": { "type": "number", "description": "add, edit. The whole size of a work in hours, only if said; half hours." },
          "steps": { "type": "array", "items": { "type": "string" }, "description": "add. The parts of a work, only if said." },
          "amount": { "type": "number", "description": "close_part (required). Done today, in the work's unit (hours in halves, or steps)." },
          "text": { "type": "string", "description": "say (required). One short Turkish sentence; no exclamation mark, no praise, no guilt." },
          "question": { "type": "string", "description": "unclear. One short question." },
          "choices": { "type": "array", "items": { "type": "string" }, "description": "unclear. 2 to 4 short options." }
        }
      }
    }
  }
}
"""#

    /// The schema as JSON.
    public static var json: JSONValue { JSONValue.parse(Data(text.utf8))! }

    /// What goes on the wire: the same schema without the document keys (`$schema`, `$id`, `title`),
    /// which describe the file, not the answer.
    public static var wire: JSONValue {
        guard case .object(var o) = json else { return json }
        for k in ["$schema", "$id", "title"] { o[k] = nil }
        return .object(o)
    }
}

/// The fast path's answer: the operations schema plus `route` (place here, or hand the utterance to
/// the assistant) and `why` (logged, never branched on). Both are required, so the optional count
/// stays that of the operations schema.
public enum FastSchema {
    public static var wire: JSONValue {
        guard case .object(var o) = OperationsSchema.wire, case .object(var props)? = o["properties"] else { return OperationsSchema.wire }
        props["route"] = .object(["type": .string("string"), "enum": .array([.string("place"), .string("assistant")]),
                                  "description": .string("place: apply the ops. assistant: a question, a plan or a re-plan; the assistant takes the whole utterance.")])
        props["why"] = .object(["type": .string("string"),
                                "enum": .array(["question", "plan", "change_plan", "conflict", "unsure"].map(JSONValue.string)),
                                "description": .string("For logs only.")])
        o["properties"] = .object(props)
        o["required"] = .array([.string("route"), .string("why"), .string("ops")])
        return .object(o)
    }
}
