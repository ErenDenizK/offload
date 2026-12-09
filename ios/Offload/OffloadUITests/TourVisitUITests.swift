import XCTest

/// T97 #2: the bot visits a new thing and lands it from itself, not in the final sweep. A canned talk adds one thing
/// for today (a plain row: it had no frame yet when the tour reached it, so it was skipped and arrived with no bot).
/// The app reports the tour through -tourProbe ("visit:<id> … swept:<n>").
@MainActor
final class TourVisitUITests: XCTestCase {
    func testNewThingForTodayIsVisited() {
        continueAfterFailure = false
        let canned = #"[[{"type":"tool_use","name":"add","input":{"title":"Süt al","day":"2026-11-28","allow_similar":true,"span":"Süt al"}},{"type":"tool_use","name":"say","input":{"text":"Ekledim."}}]]"#
        let app = XCUIApplication()
        app.launchArguments += ["-firstRun", "done"]; app.launchArguments += ["-resetSample", "light", "-stillLight", "-cannedAI", canned, "-cannedDelay", "0.8",
                                "-autoSay", "Süt al", "-tourProbe"]
        app.launch()
        var probe = ""
        for _ in 0..<120 where !probe.contains("swept:") {
            usleep(250_000)
            probe = app.debugDescription.split(separator: "\n").first { $0.contains("'tour.probe'") }.map(String.init) ?? ""
        }
        XCTAssertTrue(probe.contains("swept:"), "no tour ended: \(probe)")
        XCTAssertTrue(probe.contains("visit:n1"), "the bot did not visit the new thing: \(probe)")
        XCTAssertTrue(probe.contains("swept:0"), "the new thing arrived in the sweep, not from the bot: \(probe)")
    }
}
