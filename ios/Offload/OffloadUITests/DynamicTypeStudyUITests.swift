import XCTest

/// The text-size study (docs/handoff/access_type_contrast_2026-12-10.md, part 2): the same screens at three text
/// sizes with `-dynamicTypeStudy`, written to TYPE_OUT (a folder on the Mac) as <size>_<screen>.png. TYPE_ARGS adds
/// arguments to every launch (e.g. none, to shoot the standard size without the flag for the pixel check).
@MainActor
final class DynamicTypeStudyUITests: XCTestCase {
    private let out = ProcessInfo.processInfo.environment["TYPE_OUT"] ?? "/private/tmp/typestudy"
    private let flag = (ProcessInfo.processInfo.environment["TYPE_ARGS"] ?? "-dynamicTypeStudy").split(separator: " ").map(String.init)
    private let sizes = (ProcessInfo.processInfo.environment["TYPE_SIZES"] ?? "std xxl axl").split(separator: " ").map(String.init)
    private let canned = #"[[{"type":"tool_use","name":"add","input":{"title":"Annemi ara","day":"{{today}}","when_said":"bugün","allow_similar":true,"span":"annemi ara bugün"}},{"type":"tool_use","name":"add","input":{"title":"Kira için bankaya uğra ve dekontu sakla","day":"{{tomorrow}}","allow_similar":true,"span":"kira için bankaya uğra"}},{"type":"tool_use","name":"say","input":{"text":"Bugüne ve yarına koydum."}}]]"#

    private func category(_ s: String) -> [String] {
        switch s {
        case "xxl": return ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryXXL"]
        case "axl": return ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityL"]
        default: return ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryL"]
        }
    }

    private func launch(_ size: String, _ args: [String], firstRun: String = "done") -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-firstRun", firstRun, "-stillLight", "-botStill", "-world", "stone", "-AppleLanguages", "(tr)", "-AppleLocale", "tr_TR"]
            + flag + category(size) + args
        app.launch()
        return app
    }

    private func el(_ app: XCUIApplication, _ id: String) -> XCUIElement { app.descendants(matching: .any)[id].firstMatch }

    private func save(_ name: String, _ app: XCUIApplication, settle: Double = 2) {
        Thread.sleep(forTimeInterval: settle)
        try? FileManager.default.createDirectory(atPath: out, withIntermediateDirectories: true)
        try? app.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: "\(out)/\(name).png"))
    }

    private func openStage(_ app: XCUIApplication) {
        let bot = el(app, "home.bot")
        XCTAssertTrue(bot.waitForExistence(timeout: 15)); sleep(1)
        bot.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).press(forDuration: 0.1)
    }

    func testShootScreens() {
        for size in sizes {
            var app = launch(size, ["-resetSample", "light"])
            XCTAssertTrue(el(app, "home.bot").waitForExistence(timeout: 15))
            save("\(size)_home", app)
            // A work's pop: its share row (under the work), scrolled clear of the bottom fade.
            // A slow drag held at its end: no momentum, so the same scroll every run (the pixel check compares runs).
            let from = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.8)), to = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.45))
            from.press(forDuration: 0.2, thenDragTo: to, withVelocity: 300, thenHoldForDuration: 0.6); sleep(1)
            let share = app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH %@", "Literatür özeti")).firstMatch
            if share.exists { share.tap(); save("\(size)_pop_work", app) }
            app.terminate(); app = launch(size, ["-resetSample", "light"])
            XCTAssertTrue(el(app, "strip.label").waitForExistence(timeout: 15))
            el(app, "strip.label").tap(); save("\(size)_overview", app)
            app.terminate()

            app = launch(size, ["-resetSample", "blank"]); sleep(3); save("\(size)_home_empty", app); app.terminate()

            app = launch(size, ["-resetSample", "light", "-cannedAI", canned, "-cannedDelay", "2", "-fakeVoice", "annemi ara bugün, kira için bankaya uğra"])
            openStage(app)
            // The heard rows show while the turn places (a second or two): shoot as soon as the first is there.
            if app.staticTexts["Annemi ara"].waitForExistence(timeout: 20) { save("\(size)_stage_heard", app, settle: 0.3) }
            app.terminate()

            for page in ["settings", "settings.bot"] {
                app = launch(size, ["-resetSample", "light", "-open", page]); sleep(2); save("\(size)_\(page)", app); app.terminate()
            }
            for step in ["name", "world"] {
                app = launch(size, ["-removeSample"], firstRun: step); sleep(4); save("\(size)_firstrun_\(step)", app); app.terminate()
            }
        }
    }
}
