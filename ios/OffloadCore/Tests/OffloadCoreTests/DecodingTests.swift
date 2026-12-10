import Foundation
import Testing
@testable import OffloadCore

private let valid: [String] = [
    #"{"op":"add","title":"Çamaşırları as","area":"home","group":"Ev","span":"çamaşırları asmam lazım"}"#,
    #"{"op":"add","title":"Dönem projesi","deadline":"2026-12-04","deadline_time":"17:00","hours":20}"#,
    #"{"op":"add","title":"Veri yapıları ödevi","deadline":"2026-12-03","steps":["Ağaç","Test","Rapor"]}"#,
    #"{"op":"add","title":"Diş hekimi","kind":"fixed","day":"2026-11-30","time":"16:00","minutes":45}"#,
    #"{"op":"add","title":"Fizik","kind":"fixed","weekly":"tue","time":"10:00"}"#,
    #"{"op":"add","title":"Annemi ara","day":"2026-11-28","part":"evening"}"#,
    #"{"op":"edit","id":"t1","title":"Kısa duş","group":null,"note":"Akşam","deadline":null}"#,
    #"{"op":"edit","id":"p1","deadline":"2026-12-05","deadline_time":"09:00","hours":16}"#,
    #"{"op":"close","id":"t1"}"#,
    #"{"op":"close_part","id":"p1","amount":1.5,"span":"bir buçuk saat baktım"}"#,
    #"{"op":"not_today","id":"r1"}"#,
    #"{"op":"move","id":"t1","day":"2026-12-01","time":"09:30"}"#,
    #"{"op":"drop","id":"s1"}"#,
    #"{"op":"restore","id":"s1"}"#,
    #"{"op":"close_work","id":"p1"}"#,
    #"{"op":"say","text":"Duydum."}"#,
    #"{"op":"unclear","question":"Hangi rapor bitti?","choices":["Fizik lab report'u","Veri yapıları raporu"]}"#,
    #"{"op":"unclear"}"#,
    #"{"op":"add","title":"Dişçiyi ara","day":"2026-11-29","time":"11:00","remind_minutes":30,"remind_said":"yarım saat önce"}"#,
    #"{"op":"edit","id":"t1","remind_minutes":-1,"remind_said":"haber verme"}"#,
    #"{"op":"edit","id":"t1","remind_minutes":null,"remind_said":"her zamanki gibi"}"#,
]

@Test(arguments: valid)
func decodesAndRoundTrips(_ s: String) throws {
    let o = try op(s)
    #expect(try Op(json: o.json) == o)
    let viaCodable = try JSONDecoder().decode(Op.self, from: try JSONEncoder().encode(o))
    #expect(viaCodable == o)
}

@Test func decodesMeaning() throws {
    #expect(try op(#"{"op":"not_today","id":"r1"}"#).action == .notToday("r1"))
    #expect(try op(#"{"op":"add","title":"Fizik","kind":"fixed","weekly":"tue","time":"10:00"}"#).action
        == .add(NewThing(title: "Fizik", kind: .fixed, when: .weekly(.tue, time("10:00")))))
    guard case .edit(_, let p) = try op(#"{"op":"edit","id":"t1","group":null,"note":"x"}"#).action else { Issue.record(); return }
    #expect(p.group == .clear)
    #expect(p.note == .set("x"))
    #expect(p.deadline == .unchanged)
    let r = try op(#"{"op":"add","title":"Dişçiyi ara","day":"2026-11-29","time":"11:00","remind_minutes":0,"remind_said":"saatinde"}"#)
    #expect(r.said == [.remind: "saatinde"])
    guard case .add(let n) = r.action, n.remindMinutes == 0 else { Issue.record(); return }
    guard case .edit(_, let q) = try op(#"{"op":"edit","id":"t1","remind_minutes":null,"remind_said":"her zamanki gibi"}"#).action else { Issue.record(); return }
    #expect(q.remind == .clear)
}

struct BadOp: CustomTestStringConvertible, Sendable {
    let json: String
    let error: DecodeError
    var testDescription: String { json }
}

private let bad: [BadOp] = [
    .init(json: #"{"title":"x"}"#, error: .missingField(op: "?", field: "op")),
    .init(json: #"{"op":7}"#, error: .wrongType(op: "?", field: "op", expected: "string")),
    .init(json: #"{"op":"create","title":"x"}"#, error: .unknownOp("create")),
    .init(json: #"{"op":"add"}"#, error: .missingField(op: "add", field: "title")),
    .init(json: #"{"op":"add","title":""}"#, error: .badValue(op: "add", field: "title", reason: "empty")),
    .init(json: #"{"op":"add","title":"x","priority":"high"}"#, error: .unknownField(op: "add", field: "priority")),
    .init(json: #"{"op":"add","title":"x","overdue":true}"#, error: .unknownField(op: "add", field: "overdue")),
    .init(json: #"{"op":"add","title":3}"#, error: .wrongType(op: "add", field: "title", expected: "string, got number")),
    .init(json: #"{"op":"add","title":"x","day":"2026-02-30"}"#, error: .badValue(op: "add", field: "day", reason: "'2026-02-30'")),
    .init(json: #"{"op":"add","title":"x","day":"28.11.2026"}"#, error: .badValue(op: "add", field: "day", reason: "'28.11.2026'")),
    .init(json: #"{"op":"add","title":"x","day":"2026-11-28","time":"25:00"}"#, error: .badValue(op: "add", field: "time", reason: "'25:00'")),
    .init(json: #"{"op":"add","title":"x","time":"10:00"}"#, error: .badValue(op: "add", field: "day", reason: "time or part without a day")),
    .init(json: #"{"op":"add","title":"x","day":"2026-11-28","time":"10:00","part":"evening"}"#,
          error: .badValue(op: "add", field: "part", reason: "part and time together")),
    .init(json: #"{"op":"add","title":"x","day":"2026-11-28","part":"akşam"}"#, error: .badValue(op: "add", field: "part", reason: "'akşam'")),
    .init(json: #"{"op":"add","title":"x","weekly":"tue","time":"10:00"}"#, error: .badValue(op: "add", field: "weekly", reason: "only fixed entries repeat")),
    .init(json: #"{"op":"add","title":"x","kind":"fixed","day":"2026-11-28"}"#, error: .badValue(op: "add", field: "time", reason: "a fixed entry needs a time")),
    .init(json: #"{"op":"add","title":"x","kind":"appointment"}"#, error: .badValue(op: "add", field: "kind", reason: "'appointment'")),
    .init(json: #"{"op":"add","title":"x","area":"Okul"}"#, error: .badValue(op: "add", field: "area", reason: "'Okul'")),
    .init(json: #"{"op":"add","title":"x","hours":1.3}"#, error: .badValue(op: "add", field: "hours", reason: "half hours only")),
    .init(json: #"{"op":"add","title":"x","hours":-2}"#, error: .badValue(op: "add", field: "hours", reason: "must be > 0")),
    .init(json: #"{"op":"add","title":"x","hours":"20"}"#, error: .wrongType(op: "add", field: "hours", expected: "number, got string")),
    .init(json: #"{"op":"add","title":"x","hours":true}"#, error: .wrongType(op: "add", field: "hours", expected: "number, got boolean")),
    .init(json: #"{"op":"add","title":"x","minutes":1.5}"#, error: .badValue(op: "add", field: "minutes", reason: "whole minutes up to 1440")),
    .init(json: #"{"op":"add","title":"x","steps":"a, b"}"#, error: .wrongType(op: "add", field: "steps", expected: "array, got string")),
    .init(json: #"{"op":"add","title":"x","steps":["a",2]}"#, error: .wrongType(op: "add", field: "steps", expected: "array of strings")),
    .init(json: #"{"op":"add","title":"x","deadline_time":"17:00"}"#, error: .badValue(op: "add", field: "deadline_time", reason: "without deadline")),
    .init(json: #"{"op":"add","title":"x","note":null}"#, error: .wrongType(op: "add", field: "note", expected: "a value, not null")),
    .init(json: #"{"op":"add","title":"x","remind_minutes":30}"#, error: .badValue(op: "add", field: "remind_minutes", reason: "send with remind_said")),
    .init(json: #"{"op":"add","title":"x","remind_said":"yarım saat önce"}"#, error: .badValue(op: "add", field: "remind_said", reason: "send with remind_minutes")),
    .init(json: #"{"op":"edit","id":"t1","remind_minutes":null}"#, error: .badValue(op: "edit", field: "remind_minutes", reason: "send with remind_said")),
    .init(json: #"{"op":"add","title":"x","remind_minutes":-2,"remind_said":"x"}"#,
          error: .badValue(op: "add", field: "remind_minutes", reason: "-1 (never), 0 (at its hour) or whole minutes up to 1440")),
    .init(json: #"{"op":"add","title":"x","remind_minutes":2.5,"remind_said":"x"}"#,
          error: .badValue(op: "add", field: "remind_minutes", reason: "-1 (never), 0 (at its hour) or whole minutes up to 1440")),
    .init(json: #"{"op":"add","title":"x","remind_minutes":"30","remind_said":"x"}"#, error: .wrongType(op: "add", field: "remind_minutes", expected: "number, got string")),
    .init(json: #"{"op":"move","id":"t1","day":"2026-11-29","remind_said":"x"}"#, error: .unknownField(op: "move", field: "remind_said")),
    .init(json: #"{"op":"close"}"#, error: .missingField(op: "close", field: "id")),
    .init(json: #"{"op":"close","id":5}"#, error: .wrongType(op: "close", field: "id", expected: "string, got number")),
    .init(json: #"{"op":"close","id":"t1","hours":1}"#, error: .unknownField(op: "close", field: "hours")),
    .init(json: #"{"op":"close_part","id":"p1"}"#, error: .missingField(op: "close_part", field: "amount")),
    .init(json: #"{"op":"close_part","id":"p1","amount":0}"#, error: .badValue(op: "close_part", field: "amount", reason: "must be > 0")),
    .init(json: #"{"op":"move","id":"t1"}"#, error: .missingField(op: "move", field: "day")),
    .init(json: #"{"op":"move","id":"t1","day":null}"#, error: .wrongType(op: "move", field: "day", expected: "a value, not null")),
    .init(json: #"{"op":"edit","id":"t1","deadline_time":"10:00"}"#, error: .badValue(op: "edit", field: "deadline_time", reason: "send with deadline")),
    .init(json: #"{"op":"edit","id":"t1","kind":"fixed"}"#, error: .unknownField(op: "edit", field: "kind")),
    .init(json: #"{"op":"say"}"#, error: .missingField(op: "say", field: "text")),
    .init(json: #"{"op":"say","text":"Duydum.","span":"x"}"#, error: .unknownField(op: "say", field: "span")),
    .init(json: #"{"op":"unclear","choices":["Fizik"]}"#, error: .badValue(op: "unclear", field: "choices", reason: "2 to 4 choices")),
    .init(json: #"[1,2]"#, error: .notAnObject(at: "op")),
]

@Test(arguments: bad)
func rejectsBadOperation(_ c: BadOp) {
    #expect(throws: c.error) { try op(c.json) }
}

@Test func batchKeepsGoodOpsAndReportsBadOnes() throws {
    let data = Data(#"{"ops":[{"op":"close","id":"t1"},{"op":"explode"},"x",{"op":"say","text":"Kapattım."}]}"#.utf8)
    let b = try OpDecoder.decode(data)
    #expect(b.ops.map(\.action) == [.close("t1"), .say("Kapattım.")])
    #expect(b.rejected == [1: .unknownOp("explode"), 2: .notAnObject(at: "op")])
}

@Test(arguments: [
    ("not json", DecodeError.notJSON),
    ("[]", .notAnObject(at: "$")),
    (#"{}"#, .missingField(op: "$", field: "ops")),
    (#"{"ops":{}}"#, .wrongType(op: "$", field: "ops", expected: "array")),
    (#"{"ops":[],"say":"Duydum."}"#, .unknownField(op: "$", field: "say")),
])
func rejectsBadEnvelope(_ text: String, _ error: DecodeError) {
    #expect(throws: error) { try OpDecoder.decode(Data(text.utf8)) }
}

@Test func schemaFileListsEveryOpAndField() throws {
    let url = repoRoot.appendingPathComponent("ios/OffloadCore/Schema/operations.schema.json")
    guard case .object(let root)? = JSONValue.parse(try Data(contentsOf: url)),
          case .object(let props)? = root["properties"], case .object(let ops)? = props["ops"],
          case .object(let items)? = ops["items"], case .object(let fields)? = items["properties"],
          case .object(let opField)? = fields["op"], case .array(let names)? = opField["enum"] else {
        Issue.record("schema shape")
        return
    }
    #expect(Set(names) == Set(["add", "edit", "close", "close_part", "not_today", "move", "drop", "restore", "close_work", "say", "unclear"].map(JSONValue.string)))
    let expected: Set<String> = ["op", "span", "id", "title", "kind", "area", "group", "day", "time", "part", "weekly", "minutes",
                                 "deadline", "deadline_time", "note", "hours", "steps", "amount", "text", "question", "choices", "when_said", "deadline_said",
                                 "remind_minutes", "remind_said", "after"]
    #expect(Set(fields.keys) == expected)
}
