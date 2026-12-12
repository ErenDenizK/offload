import XCTest

/// Decision log §69: a thing whose time or part of day passed on an earlier day sits in today's list, and says when
/// that was as a plain fact. On the light sample (today Saturday 28 Nov) a canned turn adds "Kargo al" today at 15:00
/// and "Çiçek sula" this evening; the app then opens 1, 3 and 8 days later (the sample's clock moved on), in Turkish
/// and English. The row reads "dün 15:00" / weekday / date, the part "dün akşam", the pop starts "Dün 15:00.", and no
/// row or pop says "gecikti" / "overdue". His words carry the day and time (a day sent with no date word in his words
/// is dropped, c01, and the thing would wait undated; no apostrophe in a launch argument: with one, -autoSay never ran). Texts are printed (ROLLED lines) and screenshots attached.
@MainActor
final class RolledRowUITests: XCTestCase {
    private struct Expect { let shift: Int; let row: String; let part: String?; let pop: String }

    private func check(lang: String, locale: String, _ cases: [Expect]) {
        let add = #"[[{"type":"tool_use","name":"add","input":{"title":"Kargo al","day":"{{today}}","time":"15:00","allow_similar":true,"span":"kargo al","when_said":"bugün saat 15"}},{"type":"tool_use","name":"add","input":{"title":"Çiçek sula","day":"{{today}}","part":"evening","allow_similar":true,"span":"çiçek sula","when_said":"akşam"}},{"type":"tool_use","name":"say","input":{"text":"ok"}}]]"#
        let langArgs = ["-AppleLanguages", "(\(lang))", "-AppleLocale", locale]
        let first = XCUIApplication()
        first.launchArguments += ["-firstRun", "done"]; first.launchArguments += ["-resetSample", "light", "-stillLight", "-cannedAI", add, "-cannedDelay", "0.5", "-autoSay", "bugün saat 15 kargo al akşam çiçek sula"] + langArgs
        first.launch()
        sleep(25)   // the canned turn places both and the tour ends
        first.terminate()
        for e in cases {
            let app = XCUIApplication()
            app.launchArguments += ["-firstRun", "done"]; app.launchArguments += ["-stillLight", "-sampleShiftDays", "\(e.shift)"] + langArgs
            app.launch()
            // A full day may offer a move first (the plan re-made on arrival): decline it.
            let no = app.buttons.matching(NSPredicate(format: "label == %@ OR label == %@", "Hayır", "No")).firstMatch
            if no.waitForExistence(timeout: 8) { no.tap(); sleep(2) }
            let row = app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH %@", "Kargo al")).firstMatch
            XCTAssertTrue(row.waitForExistence(timeout: 8), "\(lang) +\(e.shift): the passed thing is not on the home")
            print("ROLLED \(lang) +\(e.shift) row: \(row.label)")
            XCTAssertTrue(row.label.contains(e.row), "\(lang) +\(e.shift): row \"\(row.label)\" lacks \"\(e.row)\"")
            if let p = e.part {
                let r2 = app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH %@", "Çiçek sula")).firstMatch
                XCTAssertTrue(r2.waitForExistence(timeout: 5), "\(lang) +\(e.shift): the passed evening thing is not on the home")
                print("ROLLED \(lang) +\(e.shift) part row: \(r2.label)")
                XCTAssertTrue(r2.label.contains(p), "\(lang) +\(e.shift): row \"\(r2.label)\" lacks \"\(p)\"")
            }
            // A deadline whose day passed (the sample's "Burs formu") says its day, never "geçti" / "passed".
            for r in app.descendants(matching: .any).matching(identifier: "row.plate").allElementsBoundByIndex {
                let l = r.label.lowercased()
                XCTAssertFalse(l.contains("geçti") || l.contains("passed"), "status word in row: \(r.label)")
            }
            for _ in 0..<4 where row.frame.maxY > app.frame.maxY - 140 {   // under the fold: bring it up past the bot
                app.swipeUp(velocity: .slow); sleep(1)
            }
            shot("\(lang)_shift\(e.shift)_home")
            app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: row.frame.midX, dy: row.frame.midY)).tap()
            sleep(2)
            let texts = app.staticTexts.allElementsBoundByIndex.map(\.label).filter { !$0.isEmpty }
            print("ROLLED \(lang) +\(e.shift) pop: \(texts.joined(separator: " | "))")
            shot("\(lang)_shift\(e.shift)_pop")
            XCTAssertTrue(texts.contains { $0.contains(e.pop) }, "\(lang) +\(e.shift): the pop does not say \"\(e.pop)\"")
            for t in texts + [row.label] {
                let l = t.lowercased()
                XCTAssertFalse(l.contains("gecik") || l.contains("overdue") || l.contains(" late") || l.contains("geçti") || l.contains("passed"), "guilt word in: \(t)")
            }
            app.terminate()
        }
    }

    private func shot(_ name: String) {
        let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot()); a.name = name; a.lifetime = .keepAlways; add(a)
    }

    func testPassedTimeIsAPlainFactTurkish() {
        check(lang: "tr", locale: "tr_TR", [
            Expect(shift: 1, row: "dün 15:00", part: "dün akşam", pop: "Dün 15:00."),
            Expect(shift: 3, row: "cumartesi 15:00", part: nil, pop: "Cumartesi 15:00."),
            Expect(shift: 8, row: "28 Kasım 15:00", part: nil, pop: "28 Kasım 15:00."),
        ])
    }

    func testPassedTimeIsAPlainFactEnglish() {
        check(lang: "en", locale: "en_US", [
            Expect(shift: 1, row: "yesterday 3:00", part: "yesterday evening", pop: "Yesterday 3:00"),
            Expect(shift: 3, row: "Saturday 3:00", part: nil, pop: "Saturday 3:00"),
            Expect(shift: 8, row: "November 28 3:00", part: nil, pop: "November 28 3:00"),
        ])
    }
}
