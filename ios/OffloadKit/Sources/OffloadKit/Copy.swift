import OffloadCore

/// Every Turkish line the slice shows, in one place. Rules (CLAUDE.md): no exclamation marks, no
/// praise, no guilt, no "görev"; a test checks every string here.
public enum Copy {
    public static func areaName(_ a: Area) -> String {
        switch a {
        case .school: return "Okul"
        case .official: return "Resmi işler"
        case .home: return "Ev"
        case .work: return "İş"
        case .myself: return "Kendim"
        case .social: return "Sosyal"
        }
    }

    /// The calm line for a failed call. `.hold` lines always say the words are kept.
    public static func line(for f: InterpretFailure) -> String {
        switch f {
        case .offline: return "Şu an bağlanamadım. Söylediğin bende; bağlanınca yerleştiririm."
        case .timeout: return "Cevap gecikti. Söylediğin bende; birazdan yerleştiririm."
        case .noKey: return "Anlamam için bir anahtar gerekiyor. Söylediğin bende; Ayarlar'dan ekleyince yerleştiririm."
        case .keyRejected: return "Anahtar kabul edilmedi. Söylediğin bende; Ayarlar'dan bakabilirsin."
        case .spendLimit: return "Anahtarın harcama sınırına gelindi. Söylediğin bende; sınır açılınca yerleştiririm."
        case .rateLimited, .overloaded, .server: return "Şu an yoğunluk var. Söylediğin bende; birazdan yerleştiririm."
        case .refusal: return "Bunu yerleştiremedim. Sözlerin duruyor; istersen başka türlü söyle."
        case .truncated, .malformed: return "Tam anlayamadım. Sözlerin duruyor; bir daha söyler misin?"
        case .badRequest: return "Bir şey ters gitti. Sözlerin duruyor; bir daha deneyebilirsin."
        }
    }

    public static let unclear = "Tam anlayamadım, bir daha söyler misin?"
    public static let heard = "Duydum."
    public static let undone = "Geri aldım."
    public static let nothingHeard = "Bir şey duymadım."
    public static let placedLater = "Bekleyenleri yerleştirdim."

    /// When the model's line is missing or not allowed, a template line from what was applied.
    public static func template(for applied: [Op]) -> String {
        guard let first = applied.first else { return heard }
        if applied.count > 1 {
            let adds = applied.filter { if case .add = $0.action { return true } else { return false } }.count
            return adds == applied.count ? "\(countWord(adds)) şey ekledim." : "Hepsini yerleştirdim."
        }
        switch first.action {
        case .add: return "Ekledim."
        case .edit: return "Değiştirdim."
        case .close, .closeWork: return "Kapattım."
        case .closePart: return "Yaptığını yazdım."
        case .notToday: return "Bugünlük kaldırdım."
        case .move: return "Taşıdım."
        case .drop: return "Bıraktım."
        case .restore: return "Geri açtım."
        case .say, .unclear: return heard
        }
    }

    static func countWord(_ n: Int) -> String {
        let words = ["Sıfır", "Bir", "İki", "Üç", "Dört", "Beş", "Altı", "Yedi", "Sekiz", "Dokuz", "On"]
        return n < words.count ? words[n] : "\(n)"
    }

    // Pop choices (design A, reduced).
    public static let choiceDone = "Bitti"
    public static let choiceNotToday = "Bugün değil"
    public static let choiceDrop = "Bırak"

    // Settings.
    public static let settingsTitle = "Ayarlar"
    public static let keyLabel = "Claude anahtarı"
    public static let keyPrompt = "sk-ant-…"
    public static let keySaved = "Anahtar bu telefonda saklı."
    public static let keyMissing = "Henüz anahtar yok."
    public static let keyTest = "Sına"
    public static let keyValid = "Anahtar çalışıyor."
    public static let engineLabel = "Konuşma motoru"
    public static let eraseAll = "Bütün verileri sil"
    public static let eraseConfirm = "Her şey bu telefondan silinsin mi? Anahtar da silinir."
    public static let erased = "Hepsi silindi."

    public static func checkLine(_ c: KeyCheck) -> String {
        switch c {
        case .valid: return keyValid
        case .failed(.keyRejected): return "Anahtar kabul edilmedi."
        case .failed(.noKey): return keyMissing
        case .failed(.offline), .failed(.timeout): return "Şu an bağlanamadım; sonra tekrar sına."
        case .failed: return "Şu an sınayamadım; sonra tekrar dene."
        }
    }

    // Stage.
    public static let stageListening = "Dinliyorum"
    public static let stageThinking = "Yerleştiriyorum"
    public static let stageTypePrompt = "Yaz"
    public static let stageDone = "Tamam"
    public static let stageCancel = "Vazgeç"
    public static let undo = "Geri al"

    // Speech engine states.
    public static let micDenied = "Mikrofon izni kapalı. Ayarlar'dan açabilir ya da yazabilirsin."
    public static let speechDenied = "Konuşma tanıma izni kapalı. Ayarlar'dan açabilir ya da yazabilirsin."
    public static let turkishUnsupported = "Bu telefonda Türkçe konuşma tanıma yok. Şimdilik yazabilirsin."
    public static let speechUnavailable = "Konuşma tanıma şu an açılamadı. Şimdilik yazabilirsin."

    /// All fixed strings, for the copy test.
    public static var all: [String] {
        var out = [unclear, heard, undone, nothingHeard, placedLater, choiceDone, choiceNotToday, choiceDrop, settingsTitle, keyLabel,
                   keySaved, keyMissing, keyTest, keyValid, engineLabel, eraseAll, eraseConfirm, erased, stageListening, stageThinking,
                   stageTypePrompt, stageDone, stageCancel, undo, micDenied, speechDenied, turkishUnsupported, speechUnavailable]
        out += Area.allCases.map(areaName)
        let failures: [InterpretFailure] = [.noKey, .offline, .timeout, .keyRejected, .spendLimit, .rateLimited(retryAfter: nil), .overloaded,
                                            .server(status: 500), .badRequest(status: 400, type: nil), .refusal, .truncated, .malformed("")]
        out += failures.map(line(for:))
        out += failures.map { checkLine(.failed($0)) } + [checkLine(.valid)]
        return out
    }
}
