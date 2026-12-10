import XCTest

/// Batch 5, step one: the access audit (VoiceOver audit, the largest text size), and the quiet end's summary lines
/// (§83) in Turkish and English. Records findings; fails only when a screen cannot be reached.
@MainActor
final class Batch5AuditUITests: XCTestCase {
    private let tr = ["-AppleLanguages", "(tr)", "-AppleLocale", "tr_TR"]
    private let en = ["-AppleLanguages", "(en)", "-AppleLocale", "en_US"]

    private func launch(_ args: [String], lang: [String], canned: String? = nil) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-firstRun", "done", "-resetSample", "light", "-stillLight"] + (canned.map { ["-cannedAI", $0] } ?? []) + args + lang
        app.launch()
        return app
    }

    private func el(_ app: XCUIApplication, _ id: String) -> XCUIElement { app.descendants(matching: .any)[id].firstMatch }

    private func shot(_ name: String, _ app: XCUIApplication) {
        let a = XCTAttachment(screenshot: app.screenshot()); a.name = name; a.lifetime = .keepAlways; add(a)
    }

    private func audit(_ screen: String, _ app: XCUIApplication) {
        var lines: [String] = []
        try? app.performAccessibilityAudit { issue in
            let e = issue.element
            lines.append("AUDIT \(screen) | \(issue.auditType.rawValue) | \(issue.compactDescription) | \(e?.identifier ?? "") | \(e?.label ?? "") | \(e.map { "\($0.frame)" } ?? "")")
            return true   // recorded, not failed
        }
        if lines.isEmpty { lines = ["AUDIT \(screen) | none"] }
        lines.forEach { print($0) }
        let a = XCTAttachment(string: lines.joined(separator: "\n")); a.name = "audit_\(screen)"; a.lifetime = .keepAlways; add(a)
    }

    private func openStage(_ app: XCUIApplication) {
        let bot = el(app, "home.bot")
        XCTAssertTrue(bot.waitForExistence(timeout: 15), "no resting bot")
        sleep(1)
        bot.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).press(forDuration: 0.1)
    }

    func testAuditScreens() {
        // XXXL too only when asked (TEST_RUNNER_AUDIT_XXXL=1): at batch 5 it audited the same as the standard size.
        let sizes: [(String, [String])] = [("std", [])] + (ProcessInfo.processInfo.environment["AUDIT_XXXL"] != nil
            ? [("xxxl", ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"])] : [])
        for (name, size) in sizes {
            var app = launch(size, lang: tr)
            XCTAssertTrue(el(app, "home.bot").waitForExistence(timeout: 15))
            sleep(2); shot("\(name)_home", app); audit("\(name)_home", app)
            el(app, "strip.label").tap(); sleep(2); shot("\(name)_overview", app); audit("\(name)_overview", app)
            app.terminate()
            app = launch(["-speechEngine", "typed"] + size, lang: tr)
            openStage(app); sleep(2); shot("\(name)_stage", app); audit("\(name)_stage", app)
            app.terminate()
            for page in ["settings", "settings.sound", "settings.data", "settings.bot", "settings.notify"] {
                app = launch(["-open", page] + size, lang: tr)
                sleep(3); shot("\(name)_\(page)", app); audit("\(name)_\(page)", app)
                app.terminate()
            }
            app = launch(size, lang: tr)
            XCTAssertTrue(el(app, "home.bot").waitForExistence(timeout: 15)); sleep(2)
            let row = app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH %@", "row.")).firstMatch
            if row.exists { row.tap(); sleep(2); shot("\(name)_pop", app); audit("\(name)_pop", app) } else { print("AUDIT \(name)_pop | no row found") }
            app.terminate()
        }
    }

    /// §83: a plain capture ends quiet; the line he sees is the app's own summary. Each case in tr and en.
    func testQuietEndSummaryLines() {
        let cases: [(String, String)] = [
            ("addOne", #"[[{"type":"tool_use","name":"add","input":{"title":"Annemi ara","day":"{{today}}","when_said":"bugün","allow_similar":true,"span":"annemi ara bugün"}}]]"#),
            ("addTwo", #"[[{"type":"tool_use","name":"add","input":{"title":"Annemi ara","day":"{{today}}","when_said":"bugün","allow_similar":true,"span":"annemi ara bugün"}},{"type":"tool_use","name":"add","input":{"title":"Süt al","day":"{{day+1}}","when_said":"yarın","allow_similar":true,"span":"yarın süt al"}}]]"#),
            ("close", #"[[{"type":"tool_use","name":"close","input":{"id":"dus","span":"duşu aldım"}}]]"#),
            ("move", #"[[{"type":"tool_use","name":"move","input":{"id":"dus","day":"{{day+1}}","when_said":"yarın","span":"duşu yarına"}}]]"#),
            ("drop", #"[[{"type":"tool_use","name":"drop","input":{"id":"sticker","span":"sticker'ı boşver"}}]]"#),
            ("notToday", #"[[{"type":"tool_use","name":"not_today","input":{"id":"dus","span":"duş bugün olmaz"}}]]"#),
        ]
        for (lname, lang) in [("tr", tr), ("en", en)] {
            for (name, script) in cases {
                let app = launch(["-autoSay", "annemi ara bugün", "-cannedDelay", "0.5"], lang: lang, canned: script)
                sleep(9)
                shot("summary_\(lname)_\(name)", app)
                let texts = app.staticTexts.allElementsBoundByIndex.prefix(40).map(\.label).filter { !$0.isEmpty }
                print("SUMMARY \(lname) \(name) | " + texts.joined(separator: " ¦ "))
                app.terminate()
            }
        }
    }
}
