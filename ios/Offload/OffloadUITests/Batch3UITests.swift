import XCTest

/// Batch 3 (docs/handoff/mac_batches_2026-12-09.md): talk survives interruptions.
@MainActor
final class Batch3UITests: XCTestCase {
    private let tr = ["-AppleLanguages", "(tr)", "-AppleLocale", "tr_TR"]
    private let canned = #"[[{"type":"tool_use","name":"add","input":{"title":"Annemi ara","day":"{{today}}","when_said":"bugün","allow_similar":true,"span":"annemi ara bugün"}},{"type":"tool_use","name":"say","input":{"text":"Bugüne koydum."}}]]"#

    private func launch(_ args: [String]) -> XCUIApplication {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-firstRun", "done", "-resetSample", "light", "-stillLight", "-cannedAI", canned] + args + tr
        app.launch()
        return app
    }

    private func el(_ app: XCUIApplication, _ id: String) -> XCUIElement { app.descendants(matching: .any)[id].firstMatch }

    private func shot(_ name: String, _ app: XCUIApplication) {
        let a = XCTAttachment(screenshot: app.screenshot()); a.name = name; a.lifetime = .keepAlways; add(a)
    }

    private func openStage(_ app: XCUIApplication) {
        let bot = el(app, "home.bot")
        XCTAssertTrue(bot.waitForExistence(timeout: 15), "no resting bot")
        sleep(1)
        bot.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).press(forDuration: 0.1)
    }

    /// 3.1: leaving while typing keeps the draft on the stage; nothing is sent.
    func testLeavingWhileTypingKeepsTheDraft() {
        let app = launch(["-speechEngine", "typed"])
        openStage(app)
        sleep(2)
        app.typeText("annemi ara bugün")
        sleep(1)
        XCUIDevice.shared.press(.home)
        sleep(3)
        app.activate()
        sleep(3)
        shot("3.1_back", app)
        XCTAssertTrue(app.debugDescription.contains("annemi ara bugün"), "the draft is gone")
        XCTAssertFalse(app.staticTexts["Annemi ara"].exists, "the half-typed sentence was placed")
    }

    /// 3.2: an interruption while the voice listens: the words go into the field, unsent, with the calm note.
    func testInterruptionKeepsTheWordsUnsent() {
        let app = launch(["-fakeVoice", "annemi ara bugün", "-interruptAfter", "0.6"])
        openStage(app)
        let note = app.staticTexts["Araya bir şey girdi. Söylediğin burada duruyor; yazarak ya da mikrofonla sürdürebilirsin."]
        XCTAssertTrue(note.waitForExistence(timeout: 8), "no interruption note")
        sleep(5)   // past both silence windows (1.8 s and 3 s)
        shot("3.2_interrupted", app)
        XCTAssertTrue(app.debugDescription.contains("annemi ara bugün"), "the words are gone")
        XCTAssertFalse(app.staticTexts["Annemi ara"].exists, "the interrupted sentence was placed")
    }

    /// 3.3: the day-change notice makes one `.appeared`.
    func testDayChangeAppearsOnce() {
        let app = launch(["-postDayChangeAfter", "6"])
        let probe = el(app, "debug.appeared")
        XCTAssertTrue(probe.waitForExistence(timeout: 15))
        sleep(1)
        let before = Int(probe.value as? String ?? "") ?? -1
        sleep(8)
        let after = Int(app.descendants(matching: .any)["debug.appeared"].firstMatch.value as? String ?? "") ?? -1
        XCTAssertEqual(after, before + 1, "the day change did not appear once (\(before) → \(after))")
    }

    /// 3.5: the wait phase after a placed exchange: the past rows wear the filled mark.
    func testPastRowsHaveLanded() {
        let app = launch(["-autoSay", "annemi ara bugün", "-waitPhase"])
        XCTAssertTrue(el(app, "stage.settings").waitForExistence(timeout: 45), "no wait phase")
        sleep(2)
        shot("3.5_pastRows", app)
    }
}
