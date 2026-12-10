import XCTest

/// Notifications that ask, the app side (ios/handoff_asks_app_side.md §4). The app's debug clock (`-clockAt`,
/// `-clockDay`) stands the day where the test needs it; the pending list is read from `debug.pending` (an ask reads
/// "ask HH:mm|body|category", its planned slot); a button is delivered before the open with `-askAnswerTwice`.
@MainActor
final class AsksUITests: XCTestCase {
    private let tr = ["-AppleLanguages", "(tr)", "-AppleLocale", "tr_TR"]
    private let line = "ask 20:30|Dişçiyi ara duruyor. Yarın 11:00 olsun mu?|ask.passed"

    private func launch(_ args: [String]) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-firstRun", "done", "-removeSample"] + args + tr + ["-stillLight"]
        app.launch()
        return app
    }

    private func pending(_ app: XCUIApplication) -> [String] {
        let e = app.descendants(matching: .any)["debug.pending"]
        guard e.waitForExistence(timeout: 10) else { return [] }
        return ((e.value as? String) ?? "").split(separator: "\n").map(String.init)
    }

    private func shot(_ app: XCUIApplication, _ name: String) {
        let a = XCTAttachment(screenshot: app.screenshot()); a.name = name; a.lifetime = .keepAlways; add(a)
    }

    /// Clean data; at 10:00 "Dişçiyi ara" placed for 11:00 today (reminders allowed when asked); at 19:00 with the
    /// switch on, the Session plans the ask for 20:30.
    private func planned() -> XCUIApplication {
        var app = launch(["-eraseAfter"])
        sleep(6); app.terminate()
        let script = #"[[{"type":"tool_use","name":"add","input":{"title":"Dişçiyi ara","kind":"thing","day":"{{today}}","time":"11:00","when_said":"bugün 11:00","allow_similar":true,"span":"Dişçiyi ara"}},{"type":"tool_use","name":"say","input":{"text":"Koydum."}}]]"#
        app = launch(["-clockAt", "10:00", "-cannedAI", script, "-cannedDelay", "0.5", "-autoSay", "Dişçiyi ara bugün 11:00"])
        let ask = app.buttons["Ver"].firstMatch
        if ask.waitForExistence(timeout: 40) {
            ask.tap()
            let allow = XCUIApplication(bundleIdentifier: "com.apple.springboard").buttons
                .matching(NSPredicate(format: "label IN %@", ["Allow", "İzin Ver"])).firstMatch
            if allow.waitForExistence(timeout: 8) { allow.tap() }
        }
        sleep(3); app.terminate()
        app = launch(["-clockAt", "19:00", "-asking"])
        sleep(4)
        return app
    }

    /// (1) Exactly one pending ask at 20:30, with the line and the category; the switch off withdraws it.
    func testOneAskPendingAtTheSlot() {
        var app = planned()
        let lines = pending(app)
        XCTAssertEqual(lines.filter { $0.hasPrefix("ask ") }, [line], "pending: \(lines)")
        app.terminate()
        app = launch(["-clockAt", "19:00", "-open", "settings.notify"])
        let sw = app.descendants(matching: .any)["settings.notify.ask"].firstMatch
        XCTAssertTrue(sw.waitForExistence(timeout: 10), "no switch")
        shot(app, "asks_settings_on")
        sw.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).press(forDuration: 0.1)
        sleep(2)
        XCTAssertTrue(pending(app).filter { $0.hasPrefix("ask ") }.isEmpty, "switch off, ask still pending: \(pending(app))")
        shot(app, "asks_settings_off")
    }

    /// (2) "Yarına al" delivered twice moves the thing once: tomorrow's reminder at 11:00 is pending, and the open
    /// shows the line with "Geri al"; the undo takes it back.
    func testTomorrowTwiceAppliesOnceThenUndo() {
        var app = planned()
        XCTAssertTrue(pending(app).contains(line), "not planned: \(pending(app))")
        app.terminate()
        app = launch(["-clockAt", "20:35", "-askAnswerTwice", "ask.tomorrow"])
        let notice = app.staticTexts["home.askNotice"].firstMatch
        XCTAssertTrue(notice.waitForExistence(timeout: 10), "no line at the open")
        XCTAssertEqual(notice.label, "Dişçiyi ara: bildirimden taşıdım.")
        sleep(2)
        let after = pending(app)
        XCTAssertTrue(after.contains("11:00|Şimdi: Dişçiyi ara."), "no reminder tomorrow: \(after)")
        XCTAssertEqual(after.filter { $0.contains("Dişçiyi ara") && !$0.hasPrefix("thing|") }.count, 1, "moved more than once: \(after)")
        XCTAssertTrue(after.contains("thing|Dişçiyi ara|+1") && after.contains("askSaved:1"), "not moved once to tomorrow: \(after)")
        XCTAssertTrue(after.filter { $0.hasPrefix("ask ") }.isEmpty, "an ask still pending: \(after)")
        shot(app, "asks_home_line")
        let undo = app.descendants(matching: .any)["home.askNotice.undo"].firstMatch
        XCTAssertTrue(undo.exists, "no Geri al")
        undo.tap()
        sleep(2)
        XCTAssertFalse(undo.exists, "Geri al still there after the undo")
        XCTAssertFalse(pending(app).contains("11:00|Şimdi: Dişçiyi ara."), "undo left tomorrow's reminder: \(pending(app))")
        shot(app, "asks_home_undone")
    }

    /// The answer came after its target hour passed: nothing changes, and the open says so.
    func testStaleAnswerShowsTheStaleLine() {
        var app = planned()
        app.terminate()
        app = launch(["-clockDay", "1", "-clockAt", "11:30", "-askAnswerTwice", "ask.tomorrow"])
        let notice = app.staticTexts["home.askNotice"].firstMatch
        XCTAssertTrue(notice.waitForExistence(timeout: 10), "no line at the open")
        XCTAssertEqual(notice.label, "Dişçiyi ara için bildirimdeki soru eskimişti; bir şey değiştirmedim.")
        XCTAssertFalse(app.descendants(matching: .any)["home.askNotice.undo"].exists, "Geri al on a stale line")
        shot(app, "asks_home_stale")
    }

    /// The switch is dimmed and inactive while reminders are off.
    func testSwitchDimmedWithoutReminders() {
        var app = launch(["-eraseAfter"])
        sleep(6); app.terminate()
        app = launch(["-open", "settings.notify"])
        let sw = app.descendants(matching: .any)["settings.notify.ask"].firstMatch
        XCTAssertTrue(sw.waitForExistence(timeout: 10), "no switch")
        XCTAssertFalse(sw.isEnabled, "the ask switch works while reminders are off")
        shot(app, "asks_settings_dimmed")
    }

    /// The other kind: tomorrow holds a long fixed entry and five things, so one small thing should move on. At 19:00
    /// one pending ask at 20:30 in `ask.full`; "Ertesi güne al" delivered twice moves it once, and the open says so.
    func testFullTomorrowAsksToMoveOne() {
        var app = launch(["-eraseAfter"])
        sleep(6); app.terminate()
        let things = ["Duş", "Masa", "Çamaşır", "Market", "Kargo"].map {
            #"{"type":"tool_use","name":"add","input":{"title":"\#($0)","day":"{{day+1}}","when_said":"yarın","allow_similar":true,"span":"\#($0.lowercased())"}}"#
        }
        let prova = #"{"type":"tool_use","name":"add","input":{"title":"Prova","kind":"fixed","day":"{{day+1}}","time":"08:30","minutes":840,"when_said":"yarın 08:30","allow_similar":true,"span":"prova"}}"#
        let script = "[[" + ([prova] + things).joined(separator: ",") + #",{"type":"tool_use","name":"say","input":{"text":"Koydum."}}]]"#
        app = launch(["-clockAt", "10:00", "-cannedAI", script, "-cannedDelay", "0.5",
                      "-autoSay", "yarın 08:30 prova, yarın duş masa çamaşır market kargo"])
        let ask = app.buttons["Ver"].firstMatch
        if ask.waitForExistence(timeout: 40) {
            ask.tap()
            let allow = XCUIApplication(bundleIdentifier: "com.apple.springboard").buttons
                .matching(NSPredicate(format: "label IN %@", ["Allow", "İzin Ver"])).firstMatch
            if allow.waitForExistence(timeout: 8) { allow.tap() }
        }
        sleep(3); app.terminate()
        app = launch(["-clockAt", "19:00", "-asking"])
        sleep(4)
        let asks = pending(app).filter { $0.hasPrefix("ask ") }
        XCTAssertEqual(asks.count, 1, "pending: \(pending(app))")
        XCTAssertTrue(asks.first?.hasPrefix("ask 20:30|Yarına hepsi sığmıyor. ") == true && asks.first?.hasSuffix(" ertesi güne alayım mı?|ask.full") == true,
                      "not the full-day ask: \(asks)")
        // The thing it names, and every open thing's day before the answer ("thing|title|+n" from today).
        let moving = asks.first.map { String($0.dropFirst("ask 20:30|Yarına hepsi sığmıyor. ".count).prefix { $0 != "|" }) }
            .map { $0.replacingOccurrences(of: " ertesi güne alayım mı?", with: "") } ?? ""
        let before = pending(app).filter { $0.hasPrefix("thing|") }
        XCTAssertEqual(before.filter { $0 == "thing|\(moving)|+1" }.count, 1, "\(moving) not on tomorrow: \(before)")
        app.terminate()
        app = launch(["-clockAt", "20:35", "-askAnswerTwice", "ask.move"])
        let notice = app.staticTexts["home.askNotice"].firstMatch
        XCTAssertTrue(notice.waitForExistence(timeout: 10), "no line at the open")
        XCTAssertTrue(notice.label.hasSuffix(": bildirimden taşıdım."), notice.label)
        sleep(2)
        // Applied once: the thing sits on the day after tomorrow exactly once, nothing else moved, and the second
        // delivery saved nothing.
        let after = pending(app)
        let rows = after.filter { $0.hasPrefix("thing|") }
        XCTAssertTrue(after.contains("askSaved:1"), "the second delivery changed something, or the first nothing: \(after)")
        XCTAssertEqual(rows.filter { $0.hasPrefix("thing|\(moving)|") }, ["thing|\(moving)|+2"], "not moved exactly once: \(rows)")
        XCTAssertEqual(rows.filter { !$0.hasPrefix("thing|\(moving)|") }, before.filter { !$0.hasPrefix("thing|\(moving)|") }, "something else moved")
        shot(app, "asks_home_full_moved")
    }
}
