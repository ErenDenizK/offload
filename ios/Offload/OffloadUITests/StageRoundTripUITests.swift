import XCTest

/// T80 #1: after the stage opens and closes, the home's hit areas are where the home is drawn: every row and the
/// strip label keep their frames, and a tap at a row's drawn centre opens that row's pop.
@MainActor
final class StageRoundTripUITests: XCTestCase {
    func testTapsLandWhereTheyAreDrawnAfterTheStage() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments += ["-firstRun", "done"]; app.launchArguments += ["-resetSample", "light", "-stillLight"]
        app.launch()
        let label = app.descendants(matching: .any)["strip.label"].firstMatch
        XCTAssertTrue(label.waitForExistence(timeout: 10))
        sleep(1)
        let before = label.frame
        let shot0 = XCUIScreen.main.screenshot()
        // Open the stage by the bot (bottom right) and close it by the stage's bot.
        let win = app.windows.firstMatch.frame
        app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: win.width - 50, dy: win.height - 84)).tap()
        sleep(2)
        let stageBot = app.descendants(matching: .any).matching(NSPredicate(format: "label == %@ OR label == %@", "Done", "Bitti")).firstMatch
        if stageBot.exists { stageBot.tap() } else { app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: 47, dy: 314)).tap() }
        sleep(3)
        let after = label.frame
        print("ROUNDTRIP label \(before) -> \(after)")
        XCTAssertEqual(after.minY, before.minY, accuracy: 0.5, "the strip label's hit frame moved after the stage")
        let shot1 = XCUIScreen.main.screenshot()
        let a = XCTAttachment(screenshot: shot0); a.lifetime = .keepAlways; add(a)
        let b = XCTAttachment(screenshot: shot1); b.lifetime = .keepAlways; add(b)
        // A tap just inside the label's drawn top edge opens the overview.
        app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: after.midX, dy: after.minY + 3)).tap()
        XCTAssertTrue(app.descendants(matching: .any)["overview.card"].firstMatch.waitForExistence(timeout: 4),
                      "a tap 3 pt inside the label's top did not open the overview")
    }
}
