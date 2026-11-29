#if DEBUG
import SwiftUI

/// Home states for the Gallery, by manifest id. Each part is placed at the rect the prototype measured for that
/// state (manifest.json `regionsAll`, bundled in debug builds), so compare.py's regions line up.
enum HomeGallery {
    @MainActor static let states: [(id: String, view: () -> AnyView)] = [
        ("home.light", { AnyView(HeaderOnly()) }),
        ("row.open", { AnyView(Placed(state: "row.open", rows: ["burs": TempDay.burs])) }),
        ("row.done", { AnyView(Placed(state: "row.done", rows: ["burs": TempDay.bursDone])) }),
        ("row.waiting", { AnyView(Placed(state: "row.waiting", rows: ["staj": TempDay.staj, "pasaport": TempDay.pasaport])) }),
        ("row.dropped", { AnyView(Placed(state: "row.dropped", rows: ["staj": TempDay.stajDropped])) }),
    ]
}

/// The manifest's measured rects (pt, in the 390 × 780 frame).
enum ReferenceManifest {
    nonisolated(unsafe) static let json: [String: Any] = {
        guard let url = Bundle.main.url(forResource: "reference_manifest", withExtension: "json"),
              let d = try? Data(contentsOf: url), let o = try? JSONSerialization.jsonObject(with: d) as? [String: Any] else { return [:] }
        return o
    }()
    static func rect(_ state: String, _ region: String) -> CGRect? {
        guard let states = json["states"] as? [String: Any], let s = states[state] as? [String: Any],
              let data = s["data"] as? [String: Any], let all = data["regionsAll"] as? [String: [Double]],
              let r = all[region], r.count == 4 else { return nil }
        return CGRect(x: r[0], y: r[1], width: r[2], height: r[3])
    }
}

/// Rows placed at their measured rects.
struct Placed: View {
    let state: String
    let rows: [String: RowModel]
    var body: some View {
        ZStack(alignment: .topLeading) {
            ForEach(rows.keys.sorted(), id: \.self) { k in
                if let r = ReferenceManifest.rect(state, k), let m = rows[k] {
                    RowView(row: m).frame(width: r.width, height: r.height).offset(x: r.minX, y: r.minY)
                }
            }
        }
        .frame(width: Gallery.canvas.width, height: Gallery.canvas.height, alignment: .topLeading)
    }
}

struct HeaderOnly: View {
    var body: some View {
        HeaderView(date: TempDay.date, sentence: TempDay.sentence, sub: TempDay.sub, height: Gallery.canvas.height)
            .frame(width: Gallery.canvas.width, height: Gallery.canvas.height, alignment: .topLeading)
    }
}

/// TEMP: a hand-copied sample of the prototype's light day (Cumartesi 28 Kasım 14:20), only until the lead's
/// generated fixtures land under design/fixtures/. Replace, do not extend.
enum TempDay {
    static let date = "Cumartesi, 28 Kasım"
    static let sentence = "Bugün beş şey sende."
    static let sub = "Yedi şey daha bende."
    static let burs = RowModel(id: "burs", area: .resmi, title: "Burs formu", facts: "", form: .passed,
                               hour: "geçti", leaf: (weekday: "Paz", day: "22"))
    static let bursDone = RowModel(id: "burs", area: .resmi, title: "Burs formu", facts: "", form: .done, note: "bitti")
    static let staj = RowModel(id: "staj", area: .is, title: "Staj maili", facts: "Perşembe'den beri", form: .quiet)
    static let pasaport = RowModel(id: "pasaport", area: .resmi, title: "Pasaport yenile", facts: "iki haftadır", form: .quiet)
    static let stajDropped = RowModel(id: "staj", area: .is, title: "Staj maili", facts: "", form: .dropped, note: "bıraktın")
}
#endif
