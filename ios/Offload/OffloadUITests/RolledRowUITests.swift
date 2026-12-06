import XCTest

/// Decision log §69: a thing whose time passed on an earlier day sits in today's list as a plain fact. On the light
/// sample (today 28 Nov) a canned turn adds "Kargo al" today at 15:00 and the app opens again one or two days later,
/// in Turkish and English: the row is on the home, its pop opens, and no row or pop says "gecikti" / "overdue". The
/// texts and screenshots are attached and printed (ROLLED lines) for the wording check. (Fixed things, like the
/// sample's classes, never roll.)
@MainActor
final class RolledRowUITests: XCTestCase {
    private func check(lang: String, locale: String, shift: Int) {
        // Today (the sample's 28 Nov) at 15:00, placed by a canned turn; then the app again, the sample's clock
        // `shift` days on.
        let add = #"[[{"type":"tool_use","name":"add","input":{"title":"Kargo al","day":"{{today}}","time":"15:00","allow_similar":true,"span":"kargo al"}},{"type":"tool_use","name":"say","input":{"text":"ok"}}]]"#
        let langArgs = ["-AppleLanguages", "(\(lang))", "-AppleLocale", locale]
        let first = XCUIApplication()
        first.launchArguments += ["-resetSample", "light", "-stillLight", "-cannedAI", add, "-cannedDelay", "0.5", "-autoSay", "kargo al"] + langArgs
        first.launch()
        sleep(20)   // the canned turn places and the tour ends
        first.terminate()
        let app = XCUIApplication()
        app.launchArguments += ["-stillLight", "-sampleShiftDays", "\(shift)"] + langArgs
        app.launch()
        // A full day may offer a move first (the plan re-made on arrival): decline it.
        let no = app.buttons.matching(NSPredicate(format: "label == %@ OR label == %@", "Hayır", "No")).firstMatch
        if no.waitForExistence(timeout: 8) { no.tap(); sleep(2) }
        let row = app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH %@", "Kargo al")).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 8), "\(lang) +\(shift): the passed thing is not on the home")
        print("ROLLED \(lang) +\(shift) row: \(row.label)")
        for _ in 0..<4 where row.frame.maxY > app.frame.maxY - 140 {   // under the fold: bring it up past the bot
            app.swipeUp(velocity: .slow); sleep(1)
        }
        shot("\(lang)_shift\(shift)_home")
        app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: row.frame.midX, dy: row.frame.midY)).tap()
        sleep(2)
        let texts = app.staticTexts.allElementsBoundByIndex.map(\.label).filter { !$0.isEmpty }
        print("ROLLED \(lang) +\(shift) pop: \(texts.joined(separator: " | "))")
        shot("\(lang)_shift\(shift)_pop")
        for t in texts + [row.label] {
            XCTAssertFalse(t.lowercased().contains("gecik") || t.lowercased().contains("overdue"), "guilt word in: \(t)")
        }
    }

    private func shot(_ name: String) {
        let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot()); a.name = name; a.lifetime = .keepAlways; add(a)
    }

    func testPassedTimeIsAPlainFactTurkish() { check(lang: "tr", locale: "tr_TR", shift: 1); check(lang: "tr", locale: "tr_TR", shift: 2) }
    func testPassedTimeIsAPlainFactEnglish() { check(lang: "en", locale: "en_US", shift: 1); check(lang: "en", locale: "en_US", shift: 2) }
}
