import Testing
@testable import OffloadCore

/// A said field is made of his words. Each row: the said field, what he said, the words he did not say.
/// A wrong refusal costs him a needless question, so most rows are variants that must pass.
private let rows: [(said: String, heard: [String], unheard: [String])] = [
    // Words he never said (live, 2026-12-06).
    ("yarın sabah 11'de", ["yarın 11'de dişçi"], ["sabah"]),
    ("yarın 11:00", ["yarın 11'de dişçi"], ["00"]),
    ("tomorrow morning 11", ["yarın 11'de"], ["morning"]),
    ("pazar", ["pazartesi toplantı var"], ["pazar"]),
    ("haftaya salı", ["hafta sonu temizlik"], ["haftaya", "salı"]),
    // Spelling, dictation and typing variants.
    ("yarın 11'de", ["yarin 11 de disci"], []),
    ("YARIN akşam", ["yarın akşam"], []),
    ("yarın akşam 7'de", ["yarın akşam yedide spor"], []),
    ("11'de", ["on birde dişçi"], []),
    ("on birde", ["11'de dişçi"], []),
    ("17.30'da", ["cuma 17.30'da team sync"], []),
    ("yarına", ["duşu yarın yap"], []),
    ("cumaya kadar", ["cuma günü teslim, kadar sürer"], []),
    ("on buçukta", ["akşam on buçuğa kadar sinemadayım"], []),
    ("hafta sonu", ["haftasonu temizlik"], []),
    ("Friday'e kadar", ["lab report friday e kadar"], []),
    ("yarın", ["tomorrow call mom"], []),
    // His answer to a question, in a later message of the same exchange.
    ("yarın sabah 11'de", ["yarın 11'de dişçi", "sabah"], []),
    ("yarın 23:00", ["yarın 11'de dişçi", "23:00"], []),
    // A unit of time in the other language (n12, live 2026-12-10), and the number words with it.
    ("in two gün", ["in two days report review"], []),
    ("iki gün", ["in 2 days report review"], []),
    ("3 days", ["3 gün sonra"], []),
    ("iki hafta", ["in two weeks"], []),
    ("bir ay", ["in one month"], []),
    ("iki saat", ["two hours of reading"], []),
    ("on dakika", ["ten minutes"], []),
    ("2 months", ["iki aya kadar"], []),
    // Different units never match each other.
    ("iki hafta", ["in two days"], ["hafta"]),
    ("bir saat", ["one minute"], ["saat"]),
    // A word from another clause is his word: this check cannot see which thing it was said about.
    ("bugün", ["bugün market, bir de dişçiyi ara"], []),
]

@Test func aSaidFieldIsMadeOfHisWords() {
    let r = TableDateResolver(.mixed)
    for row in rows {
        #expect(r.unheard(row.said, in: row.heard) == row.unheard, "\(row.said) / \(row.heard)")
    }
}
