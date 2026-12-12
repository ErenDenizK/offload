import XCTest

/// T80 #1 (b): a touch during the placing tour finishes it at once, and the home is then at its final layout: the
/// new row is shown and no row moves afterwards (on his phone a row slid 56 pt down well after an add).
@MainActor
final class TourCutUITests: XCTestCase {
    func testTouchMidTourLeavesTheFinalLayout() {
        continueAfterFailure = false
        let app = XCUIApplication()
        let canned = #"[[{"type":"tool_use","name":"add","input":{"title":"Süt al","allow_similar":true,"span":"Süt al"}},{"type":"tool_use","name":"say","input":{"text":"Sütü ekledim."}}]]"#
        app.launchArguments += ["-firstRun", "done"]; app.launchArguments += ["-resetSample", "light", "-stillLight", "-cannedAI", canned, "-cannedDelay", "0.8",
                                "-autoSay", "Yarın süt almam lazım", "-AppleLanguages", "(tr)", "-AppleLocale", "tr_TR"]
        app.launch()
        let stageBot = app.descendants(matching: .any)["stage.bot"].firstMatch
        XCTAssertTrue(stageBot.waitForExistence(timeout: 15), "the stage did not open")
        let closed = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: stageBot)
        XCTAssertEqual(XCTWaiter().wait(for: [closed], timeout: 20), .completed, "the stage did not close")
        // §96: the stage's bot leaves for the tour while the heard sentence is still held, and a tap there ends that
        // hold (the tour starts). So a first touch may only end the hold; the second, a beat later, cuts the tour (on
        // a quiet part of the home, where it does nothing else).
        let quiet = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.18))
        quiet.tap()
        usleep(400_000)
        quiet.tap()
        sleep(1)
        // Rows of the light sample (the new one lands in Bekleyenler, which a cut tour may leave closed). Their
        // distances from one another must not change after the cut; a scroll moves them all alike.
        let rows = ["Literatür özeti", "Sonuç bölümünü yaz", "Burs formu", "Staj maili", "Pasaport yenile", "Bekleyenler", "Süt al"]
        // Pinned to the home's own rows (row.plate) so a deadline card in the strip with the same title (one combined
        // element or not) is never the match; "Bekleyenler" is the stack's own text, not a row.
        let plates = app.descendants(matching: .any).matching(identifier: "row.plate")
        func frames() -> [String: CGFloat] {
            var f: [String: CGFloat] = [:]
            for r in rows {
                let e = r == "Bekleyenler" ? app.staticTexts[r].firstMatch
                    : plates.matching(NSPredicate(format: "label BEGINSWITH %@", r)).firstMatch
                if e.exists { f[r] = e.frame.minY }
            }
            return f
        }
        let after = frames()
        XCTAssertGreaterThan(after.count, 3, "the home's rows are not found after the cut")
        sleep(8)
        let later = frames()
        guard let anchor = after.keys.sorted().first(where: { later[$0] != nil }) else { return XCTFail("no row kept") }
        for (r, a) in after {
            guard let b = later[r] else { XCTFail("\(r) left the home after the cut"); continue }
            let moved = (b - later[anchor]!) - (a - after[anchor]!)
            XCTAssertEqual(moved, 0, accuracy: 1, "\(r) slid \(moved) pt against \(anchor) after the tour was cut")
        }
    }
}
