import XCTest

/// The "BUGÜN" label is not drawn over an empty today (lead, 2026-12-11): with everything on later days, "ÖNÜMÜZDE" is
/// the first section label.
@MainActor
final class TodayLabelUITests: XCTestCase {
    private func launch(_ args: [String]) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-firstRun", "done", "-removeSample", "-clockAt", "10:00"] + args
            + ["-AppleLanguages", "(tr)", "-AppleLocale", "tr_TR", "-stillLight"]
        app.launch()
        return app
    }

    func testNoTodayLabelOverAnEmptyToday() {
        var app = launch(["-eraseAfter"])
        sleep(6); app.terminate()
        let tool = #"{"type":"tool_use","name":"add","input":{"title":"Kitap iade","kind":"thing","area":"school","day":"{{day+1}}","when_said":"yarın","allow_similar":true,"span":"kitap iade"}}"#
        let script = "[[" + tool + #",{"type":"tool_use","name":"say","input":{"text":"Koydum."}}]]"#
        app = launch(["-cannedAI", script, "-cannedDelay", "0.5", "-autoSay", "Yarın kitap iade"])
        let ahead = app.staticTexts["ÖNÜMÜZDE"].firstMatch
        XCTAssertTrue(ahead.waitForExistence(timeout: 40), "no ahead label")
        sleep(3)
        XCTAssertFalse(app.staticTexts["BUGÜN"].exists, "the today label over an empty today")
        let a = XCTAttachment(screenshot: app.screenshot()); a.name = "today_label_hidden"; a.lifetime = .keepAlways; add(a)
    }
}
