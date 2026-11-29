import Foundation

/// A parsed JSON value. Operations are decoded from this by hand, so every
/// unknown field, wrong type or bad value becomes a typed error instead of a crash.
public enum JSONValue: Hashable, Sendable, Codable {
    case null
    case bool(Bool)
    case number(Double)
    case string(String)
    case array([JSONValue])
    case object([String: JSONValue])

    public init(from decoder: Decoder) throws {
        let c = try decoder.singleValueContainer()
        if c.decodeNil() { self = .null }
        else if let b = try? c.decode(Bool.self) { self = .bool(b) }
        else if let n = try? c.decode(Double.self) { self = .number(n) }
        else if let s = try? c.decode(String.self) { self = .string(s) }
        else if let a = try? c.decode([JSONValue].self) { self = .array(a) }
        else { self = .object(try c.decode([String: JSONValue].self)) }
    }

    public func encode(to encoder: Encoder) throws {
        var c = encoder.singleValueContainer()
        switch self {
        case .null: try c.encodeNil()
        case .bool(let b): try c.encode(b)
        case .number(let n): try c.encode(n)
        case .string(let s): try c.encode(s)
        case .array(let a): try c.encode(a)
        case .object(let o): try c.encode(o)
        }
    }

    /// Deeper nesting is refused, so hostile input cannot exhaust the stack.
    public static let maxDepth = 32
    /// Larger input is refused (an answer is a few kilobytes).
    public static let maxBytes = 1 << 20

    public enum Problem: Error, Hashable, Sendable {
        case tooLarge, tooDeep, invalidUTF8
        /// Two values for one key in one object (Foundation would silently keep the first).
        case duplicateKey(String)
        /// Not JSON; the byte offset where reading stopped.
        case syntax(at: Int)
    }

    /// Strict JSON (RFC 8259) read by our own parser. Foundation's decoder is not used on untrusted
    /// input: on Linux it traps (a `try!` inside it) on some malformed strings.
    public static func read(_ data: Data, maxBytes limit: Int = maxBytes) -> Result<JSONValue, Problem> {
        guard data.count <= limit else { return .failure(.tooLarge) }
        let bytes = [UInt8](data)
        guard String(decoding: bytes, as: UTF8.self).utf8.elementsEqual(bytes) else { return .failure(.invalidUTF8) }
        var p = JSONParser(b: bytes)
        do {
            let v = try p.value(depth: 0)
            p.skipSpace()
            guard p.i == bytes.count else { throw Problem.syntax(at: p.i) }
            return .success(v)
        } catch let e as Problem {
            return .failure(e)
        } catch {
            return .failure(.syntax(at: p.i))
        }
    }

    public static func parse(_ data: Data) -> JSONValue? { try? read(data).get() }

    public var typeName: String {
        switch self {
        case .null: return "null"
        case .bool: return "boolean"
        case .number: return "number"
        case .string: return "string"
        case .array: return "array"
        case .object: return "object"
        }
    }
}

private struct JSONParser {
    let b: [UInt8]
    var i = 0

    mutating func skipSpace() {
        while i < b.count, b[i] == 0x20 || b[i] == 0x0A || b[i] == 0x0D || b[i] == 0x09 { i += 1 }
    }

    func fail() -> JSONValue.Problem { .syntax(at: i) }

    mutating func expect(_ word: String) throws {
        for c in word.utf8 {
            guard i < b.count, b[i] == c else { throw fail() }
            i += 1
        }
    }

    mutating func value(depth: Int) throws -> JSONValue {
        skipSpace()
        guard i < b.count else { throw fail() }
        switch b[i] {
        case UInt8(ascii: "{"):
            guard depth < JSONValue.maxDepth else { throw JSONValue.Problem.tooDeep }
            i += 1
            var o: [String: JSONValue] = [:]
            skipSpace()
            if i < b.count, b[i] == UInt8(ascii: "}") { i += 1; return .object(o) }
            while true {
                skipSpace()
                guard i < b.count, b[i] == UInt8(ascii: "\"") else { throw fail() }
                let k = try string()
                skipSpace()
                try expect(":")
                guard o[k] == nil else { throw JSONValue.Problem.duplicateKey(k) }
                o[k] = try value(depth: depth + 1)
                skipSpace()
                guard i < b.count else { throw fail() }
                if b[i] == UInt8(ascii: ",") { i += 1; continue }
                if b[i] == UInt8(ascii: "}") { i += 1; return .object(o) }
                throw fail()
            }
        case UInt8(ascii: "["):
            guard depth < JSONValue.maxDepth else { throw JSONValue.Problem.tooDeep }
            i += 1
            var a: [JSONValue] = []
            skipSpace()
            if i < b.count, b[i] == UInt8(ascii: "]") { i += 1; return .array(a) }
            while true {
                a.append(try value(depth: depth + 1))
                skipSpace()
                guard i < b.count else { throw fail() }
                if b[i] == UInt8(ascii: ",") { i += 1; continue }
                if b[i] == UInt8(ascii: "]") { i += 1; return .array(a) }
                throw fail()
            }
        case UInt8(ascii: "\""): return .string(try string())
        case UInt8(ascii: "t"): try expect("true"); return .bool(true)
        case UInt8(ascii: "f"): try expect("false"); return .bool(false)
        case UInt8(ascii: "n"): try expect("null"); return .null
        default: return .number(try number())
        }
    }

    mutating func digits() -> Int {
        let start = i
        while i < b.count, (0x30...0x39).contains(b[i]) { i += 1 }
        return i - start
    }

    mutating func number() throws -> Double {
        let start = i
        if i < b.count, b[i] == UInt8(ascii: "-") { i += 1 }
        guard i < b.count else { throw fail() }
        if b[i] == UInt8(ascii: "0") { i += 1 } else if digits() == 0 { throw fail() }
        if i < b.count, b[i] == UInt8(ascii: ".") { i += 1; guard digits() > 0 else { throw fail() } }
        if i < b.count, b[i] == UInt8(ascii: "e") || b[i] == UInt8(ascii: "E") {
            i += 1
            if i < b.count, b[i] == UInt8(ascii: "+") || b[i] == UInt8(ascii: "-") { i += 1 }
            guard digits() > 0 else { throw fail() }
        }
        guard let n = Double(String(decoding: b[start..<i], as: UTF8.self)), n.isFinite else { throw fail() }
        return n
    }

    mutating func hex4() throws -> UInt32 {
        guard i + 4 <= b.count, let v = UInt32(String(decoding: b[i..<(i + 4)], as: UTF8.self), radix: 16) else { throw fail() }
        i += 4
        return v
    }

    /// At an opening quote; returns the decoded string.
    mutating func string() throws -> String {
        i += 1
        var out: [UInt8] = []
        while i < b.count {
            let c = b[i]
            switch c {
            case UInt8(ascii: "\""):
                i += 1
                return String(decoding: out, as: UTF8.self)
            case UInt8(ascii: "\\"):
                i += 1
                guard i < b.count else { throw fail() }
                let e = b[i]
                i += 1
                switch e {
                case UInt8(ascii: "\""), UInt8(ascii: "\\"), UInt8(ascii: "/"): out.append(e)
                case UInt8(ascii: "b"): out.append(0x08)
                case UInt8(ascii: "f"): out.append(0x0C)
                case UInt8(ascii: "n"): out.append(0x0A)
                case UInt8(ascii: "r"): out.append(0x0D)
                case UInt8(ascii: "t"): out.append(0x09)
                case UInt8(ascii: "u"):
                    var u = try hex4()
                    if (0xD800...0xDBFF).contains(u) {
                        try expect("\\u")
                        let low = try hex4()
                        guard (0xDC00...0xDFFF).contains(low) else { throw fail() }
                        u = 0x10000 + ((u - 0xD800) << 10) + (low - 0xDC00)
                    }
                    guard let scalar = Unicode.Scalar(u) else { throw fail() }
                    out.append(contentsOf: Array(String(Character(scalar)).utf8))
                default: throw fail()
                }
            default:
                guard c >= 0x20 else { throw fail() }  // control characters must be escaped
                out.append(c)
                i += 1
            }
        }
        throw fail()
    }
}
