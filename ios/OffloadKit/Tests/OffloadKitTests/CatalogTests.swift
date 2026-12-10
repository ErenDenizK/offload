import Foundation
import Testing
import OffloadCore

/// The app's String Catalogs, checked here on Linux: every `String(localized:)` key in the app's
/// Swift files exists with Turkish (source) and English values, placeholders match, nothing is
/// unused, and no value breaks the copy rules (no exclamation marks, no "görev").
private let appDir = repoRoot.appendingPathComponent("ios/Offload/Offload")

private func catalog(_ name: String) throws -> [String: [String: String]] {
    let data = try Data(contentsOf: appDir.appendingPathComponent(name))
    guard case .object(let root)? = JSONValue.parse(data), case .object(let strings)? = root["strings"] else { return [:] }
    #expect(root["sourceLanguage"] == .string("tr"))
    var out: [String: [String: String]] = [:]
    for (key, entry) in strings {
        guard case .object(let e) = entry, case .object(let locs)? = e["localizations"] else { continue }
        for (lang, loc) in locs {
            if case .object(let l) = loc, case .object(let unit)? = l["stringUnit"], case .string(let v)? = unit["value"] {
                out[key, default: [:]][lang] = v
            } else if case .object(let l) = loc, case .object(let vars)? = l["variations"], case .object(let plural)? = vars["plural"],
                      case .object(let other)? = plural["other"], case .object(let unit)? = other["stringUnit"], case .string(let v)? = unit["value"] {
                out[key, default: [:]][lang] = v   // a plural variation: its "other" form stands for the entry
            }
        }
    }
    return out
}

/// Keys of `String(localized: "...")` calls, with each `\(...)` interpolation turned into `%@`.
private func usedKeys() throws -> Set<String> {
    var keys: Set<String> = []
    let files = FileManager.default.enumerator(at: appDir, includingPropertiesForKeys: nil)!
    for case let url as URL in files where url.pathExtension == "swift" {
        let text = Array(try String(contentsOf: url, encoding: .utf8))
        let marker = Array(#"String(localized: ""#)
        var i = 0
        while i + marker.count <= text.count {
            guard Array(text[i..<(i + marker.count)]) == marker else { i += 1; continue }
            var j = i + marker.count, key = ""
            while j < text.count, text[j] != "\"" {
                if text[j] == "\\", j + 1 < text.count, text[j + 1] == "(" {
                    var depth = 0
                    j += 1
                    repeat {
                        if text[j] == "(" { depth += 1 } else if text[j] == ")" { depth -= 1 }
                        j += 1
                    } while depth > 0 && j < text.count
                    key += "%@"
                } else {
                    key.append(text[j])
                    j += 1
                }
            }
            keys.insert(key)
            i = j
        }
    }
    return keys
}

private func placeholders(_ s: String) -> Int {
    s.components(separatedBy: "%@").count - 1 + s.components(separatedBy: "%lld").count - 1 + (try! NSRegularExpression(pattern: #"%\d\$(@|lld)"#)).numberOfMatches(in: s, range: NSRange(s.startIndex..., in: s))
}

@Test func everyUsedKeyIsInTheCatalogInBothLanguages() throws {
    let strings = try catalog("Localizable.xcstrings")
    let used = try usedKeys()
    #expect(used.count > 50)
    // An interpolated Int makes the catalog key "%lld" (needed for plural variations); the scanner
    // reads every interpolation as "%@", so a used key may match in either form.
    var matched: Set<String> = []
    for key in used.sorted() {
        // A key may mix both ("%@ %@ %lld"), so fall back to the catalog key that is equal once every "%lld" reads "%@".
        let catalogKey = strings[key] != nil ? key
            : strings.keys.first { $0.replacingOccurrences(of: "%lld", with: "%@") == key } ?? key.replacingOccurrences(of: "%@", with: "%lld")
        matched.insert(catalogKey)
        let values = try #require(strings[catalogKey], "missing in Localizable.xcstrings: \(key)")
        #expect(values["tr"] != nil && values["en"] != nil, "\(key) needs tr and en")
        for (lang, v) in values {
            // A value with numbered arguments may leave one out (Turkish shows the spelled number only) or hand
            // one to a plural substitution ("%#@unit@").
            let numbered = v.contains("$") && placeholders(v) <= placeholders(key)
            #expect(placeholders(v) == placeholders(key) || numbered, "\(key) [\(lang)] placeholders")
        }
    }
    #expect(Set(strings.keys).subtracting(matched).isEmpty, "unused keys: \(Set(strings.keys).subtracting(matched).sorted())")
}

@Test func catalogValuesFollowTheCopyRules() throws {
    for name in ["Localizable.xcstrings", "InfoPlist.xcstrings"] {
        for (key, values) in try catalog(name) {
            for (lang, v) in values {
                #expect(!v.contains("!"), "\(name) \(key) [\(lang)]: no exclamation marks")
                #expect(!v.lowercased().contains("görev"), "\(name) \(key) [\(lang)]")
                for word in ["harika", "aferin", "süper", "tebrik", "bravo", "great job", "well done", "overdue", "running late", "fell behind"] {
                    #expect(!v.lowercased().contains(word), "\(name) \(key) [\(lang)]: \(word)")
                }
            }
        }
    }
}

@Test func usageDescriptionsAreLocalized() throws {
    let p = try catalog("InfoPlist.xcstrings")
    for key in ["NSMicrophoneUsageDescription", "NSSpeechRecognitionUsageDescription"] {
        #expect(p[key]?["tr"] != nil && p[key]?["en"] != nil, "\(key)")
    }
}
