import XCTest

/// Diagnosis of the first run's world step (failed 3 times in ~16 walks): the picker opens by itself, a swipe shows
/// "Tamam", "Tamam" moves the run to the voice step.
@MainActor
final class PickerOpenUITests: XCTestCase {
    private func el(_ app: XCUIApplication, _ id: String) -> XCUIElement { app.descendants(matching: .any)[id].firstMatch }
    private func v(_ app: XCUIApplication, _ id: String) -> String { el(app, id).value as? String ?? "?" }

    func testWorldStepOpensAndConfirms() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-firstRun", "world", "-world", "stone", "-removeSample", "-stillLight", "-AppleLanguages", "(tr)", "-AppleLocale", "tr_TR"]
        app.launch()
        let opened = el(app, "picker.name").waitForExistence(timeout: 10)
        if !opened { print("PICKDIAG open-fail step=\(v(app, "firstRun.probe")) picking=\(v(app, "debug.picking"))\n\(app.debugDescription)") }
        XCTAssertTrue(opened, "the picker did not open")
        sleep(1)
        let mid = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.45))
        mid.press(forDuration: 0.05, thenDragTo: mid.withOffset(CGVector(dx: -260, dy: 0)), withVelocity: 300, thenHoldForDuration: 1.0)
        XCTAssertTrue(el(app, "picker.done").waitForExistence(timeout: 5), "no Tamam after a swipe")
        el(app, "picker.done").tap()
        let end = Date().addingTimeInterval(8)
        while Date() < end, !["voice", "firstThing"].contains(v(app, "firstRun.probe")) { usleep(250_000) }
        let step = v(app, "firstRun.probe")
        if !["voice", "firstThing"].contains(step) { print("PICKDIAG done-fail step=\(step) picking=\(v(app, "debug.picking")) doneExists=\(el(app, "picker.done").exists)") }
        XCTAssertTrue(["voice", "firstThing"].contains(step), "Tamam did not move on: \(step)")   // granted permissions skip the voice step
    }

    /// The guard: the first opening draws no bar (-dropPickerBarOnce); the world step closes and reopens the picker,
    /// so the bar and Tamam come and the step moves on. Without the guard the bar never comes.
    func testWorldStepReopensAPickerWithoutItsBar() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-firstRun", "world", "-world", "stone", "-removeSample", "-stillLight", "-dropPickerBarOnce",
                               "-AppleLanguages", "(tr)", "-AppleLocale", "tr_TR"]
        app.launch()
        XCTAssertTrue(el(app, "firstRun.probe").waitForExistence(timeout: 15))
        XCTAssertTrue(el(app, "picker.name").waitForExistence(timeout: 10), "the guard did not reopen the picker")
        XCTAssertEqual(v(app, "firstRun.probe"), "world")
        sleep(1)
        let mid = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.45))
        mid.press(forDuration: 0.05, thenDragTo: mid.withOffset(CGVector(dx: -260, dy: 0)), withVelocity: 300, thenHoldForDuration: 1.0)
        XCTAssertTrue(el(app, "picker.done").waitForExistence(timeout: 5), "no Tamam after a swipe")
        el(app, "picker.done").tap()
        let end = Date().addingTimeInterval(8)
        while Date() < end, !["voice", "firstThing"].contains(v(app, "firstRun.probe")) { usleep(250_000) }
        XCTAssertTrue(["voice", "firstThing"].contains(v(app, "firstRun.probe")), "Tamam did not move on")
    }
}
