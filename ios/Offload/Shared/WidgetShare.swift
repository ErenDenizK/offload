import Foundation
import Security

/// What the home-screen widget shows: the deadline strip's next deadlines, in the world's tones, already worded.
/// Written by the app on every save; read by the widget. Holds only his deadlines (title, area, day, hour) and the
/// colours to draw them: never the key, the trace, the cost log, the queue or what he said.
struct WidgetSnapshot: Codable, Sendable, Equatable {
    struct Tone: Codable, Sendable, Equatable { var r, g, b, a: Double }
    struct Item: Codable, Sendable, Equatable {
        var id: String
        var title: String
        var areaName: String
        /// yyyy-MM-dd
        var day: String
        /// The word on the day itself ("23:59", or "bugün" without an hour).
        var onTheDay: String
        var weekday: String
        var dayNumber: String
        var card: Tone, areaText: Tone, dueText: Tone, titleText: Tone
        var leafBand: Tone, leafBandText: Tone, leafDay: Tone, leafDayText: Tone
    }
    /// The day the words were made for (yyyy-MM-dd); `daysWords[n]` is "n gün".
    var madeOn: String
    /// The app's clock against the real one (seconds): 0 in use; the debug sample runs on its own day.
    var clockOffset: Double = 0
    var daysWords: [String]
    var label: String
    var none: String
    var groundTop: Tone, groundDeep: Tone, fg2: Tone, fg3: Tone
    var items: [Item]
}

/// The one shared Keychain item (WidgetShare): this device only, never synced, readable after the first unlock. A
/// Personal Team has no App Groups (ios/reports/widget_2026-12/FEASIBILITY.md); with the paid membership this moves to
/// an App Group file. The group comes from the bundle's `OffloadShareGroup` key; without it nothing is written.
enum WidgetShare {
    static let kind = "OffloadDeadlines"
    private static let service = "offload.widget", account = "snapshot"
    private static var group: String? {
        (Bundle.main.object(forInfoDictionaryKey: "OffloadShareGroup") as? String).flatMap { $0.isEmpty || $0.contains("$(") ? nil : $0 }
    }
    private static func query(_ group: String) -> [String: Any] {
        [kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: service, kSecAttrAccount as String: account,
         kSecAttrAccessGroup as String: group, kSecAttrSynchronizable as String: false]
    }

    /// True when the copy changed (the caller then asks WidgetKit to reload).
    @discardableResult
    static func write(_ s: WidgetSnapshot) -> Bool {
        guard let group, let data = try? JSONEncoder().encode(s) else { return false }
        var q = query(group); q[kSecReturnData as String] = true
        var old: CFTypeRef?
        if SecItemCopyMatching(q as CFDictionary, &old) == errSecSuccess, (old as? Data) == data { return false }
        let base = query(group)
        let update = [kSecValueData as String: data, kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly] as [String: Any]
        if SecItemUpdate(base as CFDictionary, update as CFDictionary) == errSecItemNotFound {
            SecItemAdd(base.merging(update) { $1 } as CFDictionary, nil)
        }
        return true
    }

    static func read() -> WidgetSnapshot? {
        guard let group else { return nil }
        var q = query(group); q[kSecReturnData as String] = true
        var out: CFTypeRef?
        guard SecItemCopyMatching(q as CFDictionary, &out) == errSecSuccess, let d = out as? Data else { return nil }
        return try? JSONDecoder().decode(WidgetSnapshot.self, from: d)
    }

    static func erase() {
        guard let group else { return }
        SecItemDelete(query(group) as CFDictionary)
    }
}
