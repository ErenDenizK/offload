import XCTest

/// Settings (§60) and the world picker (§63): settings opens from the stage's resting bar; the picker's swipe changes
/// the world under the finger and Tamam keeps it.
@MainActor
final class SettingsUITests: XCTestCase {
    /// The wait phase's bar has the settings control on its left; it turns the stage into settings.
    func testSettingsFromTheStagesRestingBar() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments += ["-resetSample", "light", "-stillLight", "-waitPhase"]
        app.launch()
        let gear = app.descendants(matching: .any)["stage.settings"].firstMatch
        XCTAssertTrue(gear.waitForExistence(timeout: 10), "no settings control on the resting bar")
        sleep(1)
        gear.tap()
        XCTAssertTrue(app.descendants(matching: .any)["settings.ortam"].firstMatch.waitForExistence(timeout: 5), "settings did not open")
    }

    /// A sideways swipe on the picker changes the world; Tamam closes it.
    func testPickerSwipeChangesTheWorld() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments += ["-resetSample", "light", "-stillLight", "-open", "picker"]
        app.launch()
        let name = app.staticTexts["picker.name"].firstMatch
        XCTAssertTrue(name.waitForExistence(timeout: 10), "the picker did not open")
        let before = name.label
        let mid = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        // Stone is first: swipe toward the next world; water is last: swipe back.
        let dx: CGFloat = (before == "Taş" || before == "Stone") ? -260 : 260
        mid.press(forDuration: 0.05, thenDragTo: mid.withOffset(CGVector(dx: dx, dy: 0)), withVelocity: 300, thenHoldForDuration: 0.5)
        let changed = XCTNSPredicateExpectation(predicate: NSPredicate(format: "label != %@", before), object: name)
        XCTAssertEqual(XCTWaiter().wait(for: [changed], timeout: 5), .completed, "the swipe did not change the world")
        app.buttons["picker.done"].tap()
        let gone = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: name)
        XCTAssertEqual(XCTWaiter().wait(for: [gone], timeout: 5), .completed, "Tamam did not close the picker")
    }
}
