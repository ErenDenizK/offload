import XCTest

/// Batch 4 (docs/handoff/mac_batches_2026-12-09.md): one press, one contact.
@MainActor
final class Batch4UITests: XCTestCase {
    /// 4.6: a thing closed on the stage plays the pop's contact for it (tick), not the plain land.
    func testClosedOnTheStageTicks() {
        continueAfterFailure = false
        let close = #"[[{"type":"tool_use","name":"close","input":{"id":"dus","span":"duşu aldım"}},{"type":"tool_use","name":"say","input":{"text":"Kapattım."}}]]"#
        let app = XCUIApplication()
        app.launchArguments = ["-firstRun", "done", "-resetSample", "light", "-stillLight", "-cannedAI", close, "-autoSay", "duşu aldım",
                               "-AppleLanguages", "(tr)", "-AppleLocale", "tr_TR"]
        app.launch()
        let probe = app.descendants(matching: .any)["debug.contact"].firstMatch
        XCTAssertTrue(probe.waitForExistence(timeout: 15))
        var seen = ""
        for _ in 0..<60 where seen.isEmpty {
            usleep(250_000)
            seen = app.descendants(matching: .any)["debug.contact"].firstMatch.value as? String ?? ""
        }
        XCTAssertEqual(seen, "tick", "the placing's contact")
    }
}
