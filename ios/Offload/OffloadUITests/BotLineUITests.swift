import XCTest

/// The bot's line leaves by itself (D51 #11 "Geri al never leaves", D53 #7): after a placing it shows, then goes after
/// NativeChoices.lineLife (8 s) without a touch.
@MainActor
final class BotLineUITests: XCTestCase {
    func testLineLeavesByItself() {
        continueAfterFailure = false
        let app = XCUIApplication()
        let canned = #"[[{"type":"tool_use","name":"add","input":{"title":"Süt al","allow_similar":true,"span":"Süt al"}},{"type":"tool_use","name":"say","input":{"text":"Sütü ekledim."}}]]"#
        app.launchArguments += ["-firstRun", "done"]; app.launchArguments += ["-resetSample", "light", "-stillLight", "-cannedAI", canned, "-cannedDelay", "0.5", "-autoSay", "Süt al"]
        app.launch()
        let line = app.descendants(matching: .any)["bot.line"].firstMatch
        XCTAssertTrue(line.waitForExistence(timeout: 30), "the bot's line did not come")
        let shownAt = Date()
        let gone = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: line)
        XCTAssertEqual(XCTWaiter().wait(for: [gone], timeout: 14), .completed, "the line did not leave by itself")
        XCTAssertGreaterThan(Date().timeIntervalSince(shownAt), 6, "the line left too early")
    }
}
