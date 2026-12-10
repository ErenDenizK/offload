import XCTest

/// Reminders, the app side (ios/handoff_reminders_app_side.md §5): a fixed entry gets exactly one pending request, its
/// lead before, with the planned line; "Kapat" delivered twice closes the thing once and leaves nothing pending for it.
/// The pending list is read from a debug element (`debug.pending`: "done:N", then "HH:mm|body" lines).
@MainActor
final class RemindersUITests: XCTestCase {
    private let tr = ["-AppleLanguages", "(tr)", "-AppleLocale", "tr_TR"]

    private func launch(_ args: [String]) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-firstRun", "done"] + args + tr + ["-stillLight"]
        app.launch()
        return app
    }

    /// A clock time about two hours from now on five-minute steps, and the day word for the canned script.
    private func later() -> (time: String, fire30: String, day: String) {
        var c = Calendar(identifier: .gregorian); c.timeZone = .current
        let t = Date().addingTimeInterval(2 * 3600)
        let m = c.component(.minute, from: t) / 5 * 5, h = c.component(.hour, from: t)
        let start = c.date(bySettingHour: h, minute: m, second: 0, of: t)!
        let f = DateFormatter(); f.dateFormat = "HH:mm"
        let day = c.isDateInToday(start) ? "{{today}}" : "{{day+1}}"
        return (f.string(from: start), f.string(from: start.addingTimeInterval(-1800)), day)
    }

    private func canned(_ title: String, kind: String, time: String, day: String) -> String {
        #"[[{"type":"tool_use","name":"add","input":{"title":"\#(title)","kind":"\#(kind)","day":"\#(day)","time":"\#(time)","when_said":"\#(day == "{{today}}" ? "bugün" : "yarın") \#(time)","allow_similar":true,"span":"\#(title)"}},{"type":"tool_use","name":"say","input":{"text":"Koydum."}}]]"#
    }

    private func pending(_ app: XCUIApplication) -> [String] {
        let e = app.descendants(matching: .any)["debug.pending"]
        guard e.waitForExistence(timeout: 10) else { return [] }
        return ((e.value as? String) ?? "").split(separator: "\n").map(String.init)
    }

    /// Clean data, then one canned turn; the one question answered "Ver" and iOS's dialog allowed (when they come).
    private func placeOne(_ title: String, kind: String, time: String, day: String) -> XCUIApplication {
        var app = launch(["-removeSample", "-eraseAfter"])
        sleep(6); app.terminate()
        app = launch(["-removeSample", "-cannedAI", canned(title, kind: kind, time: time, day: day), "-cannedDelay", "0.5", "-autoSay", "\(title) \(day == "{{today}}" ? "bugün" : "yarın") \(time)"])
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        let ask = app.buttons["Ver"].firstMatch
        if ask.waitForExistence(timeout: 40) {
            let a = XCTAttachment(screenshot: app.screenshot()); a.name = "notify_ask"; a.lifetime = .keepAlways; add(a)
            ask.tap()
            let allow = springboard.buttons.matching(NSPredicate(format: "label IN %@", ["Allow", "İzin Ver"])).firstMatch
            if allow.waitForExistence(timeout: 8) { allow.tap() }
        }
        sleep(3)
        return app
    }

    func testFixedEntryHasOnePendingReminderHalfAnHourBefore() {
        let l = later()
        let app = placeOne("Coffs", kind: "fixed", time: l.time, day: l.day)
        let lines = pending(app).filter { !$0.hasPrefix("done:") }
        XCTAssertEqual(lines.filter { $0.contains("|") && !$0.hasPrefix("thing|") && !$0.hasPrefix("ask ") }, ["\(l.fire30)|\(l.time) Coffs, yarım saat sonra."], "pending: \(lines)")
        XCTAssertTrue(lines.contains("flag:11"), "allowed and on, but the agent does not hear about reminders: \(lines)")
    }

    /// The agent hears about reminders only while they can arrive: the switch turned off makes the flag and the
    /// prompt version false and leaves nothing pending; on again, both come back.
    func testSwitchDecidesTheAgentFlag() {
        let l = later()
        var app = placeOne("Coffs", kind: "fixed", time: l.time, day: l.day)
        XCTAssertTrue(pending(app).contains("flag:11"), "\(pending(app))")
        app.terminate()
        app = launch(["-open", "settings.notify"])
        let sw = app.descendants(matching: .any)["settings.notify.switch"].firstMatch
        XCTAssertTrue(sw.waitForExistence(timeout: 10), "no switch")
        sw.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).press(forDuration: 0.1)
        sleep(2)
        var lines = pending(app)
        XCTAssertTrue(lines.contains("flag:00"), "switch off, flag still on: \(lines)")
        XCTAssertFalse(lines.contains { $0.contains("|") && !$0.hasPrefix("thing|") }, "switch off, still pending: \(lines)")
        let a = XCTAttachment(screenshot: app.screenshot()); a.name = "notify_page_off"; a.lifetime = .keepAlways; add(a)
        sw.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).press(forDuration: 0.1)
        sleep(2)
        lines = pending(app)
        XCTAssertTrue(lines.contains("flag:11"), "switch on again, flag off: \(lines)")
        XCTAssertTrue(lines.contains("\(l.fire30)|\(l.time) Coffs, yarım saat sonra."), "\(lines)")
    }

    func testCloseDeliveredTwiceClosesOnce() {
        let l = later()
        var app = placeOne("Dişçiyi ara", kind: "thing", time: l.time, day: l.day)
        let before = pending(app)
        XCTAssertTrue(before.contains("\(l.time)|Şimdi: Dişçiyi ara."), "no reminder at its hour: \(before)")
        XCTAssertTrue(before.contains("done:0"), "\(before)")
        app.terminate()
        app = launch(["-reminderCloseTwice", "Dişçiyi ara"])
        sleep(8)
        let after = pending(app)
        XCTAssertTrue(after.contains("done:1"), "not closed exactly once: \(after)")
        XCTAssertFalse(after.contains { $0.contains("Dişçiyi ara") }, "still pending: \(after)")
    }
}
