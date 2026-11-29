import OffloadCore

/// The app's language. UI strings live in the app's String Catalog; the kit only says *which*
/// line to show. The bot's own words come from the model, asked for in this language.
public enum AppLanguage: String, Hashable, Codable, Sendable, CaseIterable {
    case turkish = "tr"
    case english = "en"

    /// From a BCP-47 language code ("tr", "en-GB"); anything else falls back to Turkish.
    public init(code: String?) {
        let c = (code ?? "").lowercased()
        self = c.hasPrefix("en") ? .english : .turkish
    }

    var promptName: String { self == .turkish ? "Turkish" : "English" }
}

/// What was placed, when the model's own line is missing or not allowed.
public enum PlacedSummary: Hashable, Codable, Sendable {
    case heard
    case addedOne
    case addedMany(Int)
    case changed
    case closed
    case partLogged
    case notToday
    case moved
    case dropped
    case restored
    case many

    public init(_ applied: [Op]) {
        guard let first = applied.first else { self = .heard; return }
        if applied.count > 1 {
            let adds = applied.filter { if case .add = $0.action { return true } else { return false } }.count
            self = adds == applied.count ? .addedMany(adds) : .many
            return
        }
        switch first.action {
        case .add: self = .addedOne
        case .edit: self = .changed
        case .close, .closeWork: self = .closed
        case .closePart: self = .partLogged
        case .notToday: self = .notToday
        case .move: self = .moved
        case .drop: self = .dropped
        case .restore: self = .restored
        case .say, .unclear: self = .heard
        }
    }
}

/// The bot's one line.
public enum BotLine: Hashable, Codable, Sendable {
    /// The model's own sentence, already in the app's language.
    case said(String)
    case placed(PlacedSummary)
    /// A call that did not go through; `.hold` failures always say the words are kept.
    case failure(InterpretFailure)
    /// The model's question, or the default "Tam anlayamadım" when nil.
    case unclear(question: String?)
    case undone
    case nothingHeard
}
