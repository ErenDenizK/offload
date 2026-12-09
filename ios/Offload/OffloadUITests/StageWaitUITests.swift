import XCTest

/// The stage's wait phase (prototype waiting(); NEXT.md D70 #3): the mic off, the stage open with the bot last and
/// its line; a tap on the bot closes the stage (the column's scroll view once lay over the bot and took its taps).
@MainActor
final class StageWaitUITests: XCTestCase {
    func testWaitPhaseShowsAndBotCloses() {
        continueAfterFailure = false
        let app = XCUIApplication()
        // -waitPhase: the stage opens and goes straight to waiting (the simulator has no microphone).
        app.launchArguments += ["-firstRun", "done"]; app.launchArguments += ["-resetSample", "light", "-stillLight", "-waitPhase"]
        app.launch()
        let bot = app.descendants(matching: .any)["stage.bot"].firstMatch
        XCTAssertTrue(bot.waitForExistence(timeout: 10), "the stage did not open")
        let line = app.staticTexts.containing(NSPredicate(format: "label CONTAINS[c] %@ OR label CONTAINS[c] %@", "stopped listening", "Dinlemeyi durdurdum")).firstMatch
        XCTAssertTrue(line.waitForExistence(timeout: 5), "the wait line is not shown")
        sleep(1)
        bot.tap()
        let gone = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: line)
        XCTAssertEqual(XCTWaiter().wait(for: [gone], timeout: 5), .completed, "a tap on the bot did not close the stage")
        XCTAssertTrue(app.descendants(matching: .any)["strip.label"].firstMatch.waitForExistence(timeout: 5), "the home is not back")
    }
}
