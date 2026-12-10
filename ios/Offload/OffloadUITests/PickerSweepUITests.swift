import XCTest

/// T88 #3: the picker never hangs on water. Go to water, sweep its fullness end to end several times by the vertical
/// gesture, then Tamam must still answer at once. The frame meter (-pickerMeter) writes Documents/perf_picker.json
/// for the hitch check.
@MainActor
final class PickerSweepUITests: XCTestCase {
    func testWaterFullnessSweepsNeverHang() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments += ["-firstRun", "done"]; app.launchArguments += ["-resetSample", "light", "-world", "stone", "-worldFullness", "0", "-open", "picker", "-pickerMeter", "YES"]
        app.launch()
        let name = app.descendants(matching: .any)["picker.name"].firstMatch
        XCTAssertTrue(name.waitForExistence(timeout: 20), "the picker did not open")
        sleep(2)   // the opening nudge
        let mid = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        mid.press(forDuration: 0.05, thenDragTo: mid.withOffset(CGVector(dx: -280, dy: 0)), withVelocity: 600, thenHoldForDuration: 0.2)
        sleep(2)   // arrives on water; the fullness nudge
        // The page never moves while the picker is open (T91 #5): every row's y in the tree is the same after the sweeps.
        func ys() -> [String] {
            app.debugDescription.split(separator: "\n").filter { $0.contains("StaticText") }.compactMap { l in
                l.range(of: #"\{\{[0-9.\-]+, [0-9.\-]+\}"#, options: .regularExpression).map { String(l[$0]) + String(l.suffix(40)) }
            }
        }
        let before = ys()
        let low = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.8))
        let high = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.15))
        for _ in 0..<4 {
            low.press(forDuration: 0.05, thenDragTo: high, withVelocity: 500, thenHoldForDuration: 0.1)
            high.press(forDuration: 0.05, thenDragTo: low, withVelocity: 500, thenHoldForDuration: 0.1)
        }
        let after = ys()
        XCTAssertEqual(before.prefix(12), after.prefix(12), "the page moved under the picker's vertical drag")
        let done = app.descendants(matching: .any)["picker.done"].firstMatch
        XCTAssertTrue(done.waitForExistence(timeout: 3), "Tamam is gone")
        let t0 = Date()
        done.tap()
        let gone = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: name)
        XCTAssertEqual(XCTWaiter().wait(for: [gone], timeout: 5), .completed, "the picker did not answer Tamam (hung?)")
        XCTAssertLessThan(Date().timeIntervalSince(t0), 3, "Tamam took too long")
    }

    /// Batch 2.4: while the world picker is open, the home answers no tap (no sheet, no pop); "Tamam" still closes.
    func testHomeIsDeafWhilePicking() {
        let app = XCUIApplication()
        app.launchArguments += ["-firstRun", "done", "-resetSample", "light", "-open", "picker"]
        app.launch()
        let any = app.descendants(matching: .any)
        let done = any["picker.done"].firstMatch
        XCTAssertTrue(done.waitForExistence(timeout: 15), "the picker did not open")
        sleep(1)
        let label = any["strip.label"].firstMatch
        XCTAssertTrue(label.exists)
        label.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        sleep(1)
        XCTAssertFalse(any["overview.card"].firstMatch.exists, "a sheet opened while picking")
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.4, dy: 0.62)).tap()   // the home's rows
        sleep(1)
        XCTAssertFalse(any["pop.talk"].firstMatch.exists, "a pop opened while picking")
        done.tap()
        let gone = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: done)
        XCTAssertEqual(XCTWaiter().wait(for: [gone], timeout: 5), .completed, "Tamam did not close")
        label.tap()
        XCTAssertTrue(any["overview.card"].firstMatch.waitForExistence(timeout: 5), "the home is still deaf after picking")
    }
}
