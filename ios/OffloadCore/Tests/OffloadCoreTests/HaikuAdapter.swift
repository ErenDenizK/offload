import Foundation
@testable import OffloadCore

/// The saved capture-test answers (docs/research/capture_test) use the older prompt's op format
/// (create / complete / move day:null / progress / skip / ask, `say` beside `ops`). This is the
/// smallest translation into OffloadCore's wire format; every result goes through the strict decoder.
enum HaikuAdapter {
    struct Result {
        var ops: [Op]
        /// Old ops with no counterpart in the operation set (only `skip`).
        var unsupported: [String]
    }

    static let areas: [String: Area] = ["Okul": .school, "Resmi işler": .official, "Ev": .home, "İş": .work, "Kendim": .myself, "Sosyal": .social]

    static func translate(_ answer: JSONValue) throws -> Result {
        guard case .object(let root) = answer, case .array(let old)? = root["ops"] else { throw DecodeError.notAnObject(at: "$") }
        var out = Result(ops: [], unsupported: [])
        for case .object(let o) in old {
            guard case .string(let name)? = o["op"] else { continue }
            var n: [String: JSONValue] = [:]
            func copy(_ from: String, _ to: String? = nil) { if let v = o[from], v != .null { n[to ?? from] = v } }
            copy("id"); copy("span")
            switch name {
            case "create":
                n["op"] = .string("add")
                copy("title"); copy("day"); copy("time"); copy("due", "deadline"); copy("steps")
                if case .string(let k)? = o["kind"], k == "appointment" || k == "routine" { n["kind"] = .string("fixed") }
                if case .string(let r)? = o["repeat"], r.hasPrefix("weekly:") { n["weekly"] = .string(String(r.dropFirst(7))) }
                if case .object(let m)? = o["measure"] { n["hours"] = m["hours"] }
                if case .string(let g)? = o["group"] {
                    if let a = areas[g] { n["area"] = .string(a.rawValue) } else { n["group"] = .string(g) }
                }
                // There is no place field; a place said is kept in the note.
                let note = [o["note"], o["place"]].compactMap { v -> String? in if case .string(let s)? = v { return s } else { return nil } }
                if !note.isEmpty { n["note"] = .string(note.joined(separator: " · ")) }
            case "complete": n["op"] = .string("close")
            case "drop": n["op"] = .string("drop")
            case "move":
                if o["day"] == nil || o["day"] == .null { n["op"] = .string("not_today") } else { n["op"] = .string("move"); copy("day") }
            case "progress": n["op"] = .string("close_part"); copy("hours", "amount")
            case "ask": n = ["op": .string("unclear")]; copy("question"); copy("choices")
            default: out.unsupported.append(name); continue
            }
            out.ops.append(try Op(json: .object(n)))
        }
        if case .string(let say)? = root["say"] { out.ops.append(Op(.say(say))) }
        return out
    }
}
