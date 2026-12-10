import XCTest

/// Settings (§60) and the world picker (§63): settings opens from the stage's resting bar; the picker's swipe changes
/// the world under the finger and Tamam keeps it.
@MainActor
final class SettingsUITests: XCTestCase {
    /// The wait phase's bar has the settings control on its left; it turns the stage into settings.
    func testSettingsFromTheStagesRestingBar() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments += ["-firstRun", "done"]; app.launchArguments += ["-resetSample", "light", "-stillLight", "-waitPhase"]
        app.launch()
        let gear = app.descendants(matching: .any)["stage.settings"].firstMatch
        XCTAssertTrue(gear.waitForExistence(timeout: 10), "no settings control on the resting bar")
        sleep(2)   // the resting bar settles (on a loaded Mac a tap at 1 s fell through the moving bar)
        gear.tap()
        XCTAssertTrue(app.descendants(matching: .any)["settings.ortam"].firstMatch.waitForExistence(timeout: 5), "settings did not open")
    }

    /// The picker is the home itself (§65): a sideways swipe on it changes the world; Tamam closes the picker.
    func testPickerSwipeChangesTheWorld() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments += ["-firstRun", "done"]; app.launchArguments += ["-resetSample", "light", "-stillLight", "-open", "picker"]
        app.launch()
        let name = app.descendants(matching: .any)["picker.name"].firstMatch
        if !name.waitForExistence(timeout: 30) {
            let url = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent("picker_fail.png")
            try? XCUIScreen.main.screenshot().pngRepresentation.write(to: url)
            print("DBGSHOT " + url.path)
        }
        XCTAssertTrue(name.exists, "the picker did not open")
        let before = name.label
        let mid = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.45))
        let dx: CGFloat = (before == "Taş" || before == "Stone") ? -260 : 260
        mid.press(forDuration: 0.05, thenDragTo: mid.withOffset(CGVector(dx: dx, dy: 0)), withVelocity: 300, thenHoldForDuration: 1.0)
        // Read the label from a full snapshot of the tree (an element query's label stays at its first read on the
        // iOS 26 simulator, as OverviewUITests notes).
        let target = (before == "Taş" || before == "Stone") ? ["Su", "Water"] : ["Taş", "Stone"]
        var seen = false
        for _ in 0..<40 where !seen {
            let line = app.debugDescription.split(separator: "\n").first { $0.contains("'picker.name'") } ?? ""
            seen = target.contains { line.contains("label: '\($0)'") }
            if !seen { usleep(150_000) }
        }
        XCTAssertTrue(seen, "the swipe did not change the world")
        app.descendants(matching: .any)["picker.done"].firstMatch.tap()
        let gone = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: name)
        XCTAssertEqual(XCTWaiter().wait(for: [gone], timeout: 5), .completed, "Tamam did not close the picker")
    }
}
