import XCTest

/// Batch 5 (docs/handoff/mac_batches_2026-12-09.md): access and language.
@MainActor
final class Batch5UITests: XCTestCase {
    private let tr = ["-AppleLanguages", "(tr)", "-AppleLocale", "tr_TR"]
    private let canned = #"[[{"type":"tool_use","name":"add","input":{"title":"Annemi ara","day":"{{today}}","when_said":"bugün","allow_similar":true,"span":"annemi ara bugün"}},{"type":"tool_use","name":"say","input":{"text":"Bugüne koydum."}}]]"#

    private func launch(_ args: [String], lang: [String]? = nil) -> XCUIApplication {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-firstRun", "done", "-resetSample", "light", "-stillLight", "-cannedAI", canned] + args + (lang ?? tr)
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

    /// Waits until the stage bot's label is `label` (or, for nil, until the bot is hidden from VoiceOver).
    private var seen: [String] = []
    private func waitLabel(_ app: XCUIApplication, _ label: String?, timeout: Double = 10) -> Bool {
        let end = Date().addingTimeInterval(timeout)
        while Date() < end {
            // From one snapshot of the tree (the element can leave between exists and label).
            let line = app.debugDescription.split(separator: "\n").first { $0.contains("identifier: 'stage.bot'") }
            let now = line.map { l in l.range(of: "label: '").map { r in String(l[r.upperBound...].prefix { $0 != "'" }) } ?? "" } ?? "(hidden)"
            if seen.last != now { seen.append(now) }
            if let label { if now == label { return true } } else if now == "(hidden)" { return true }
            usleep(100_000)
        }
        return false
    }

    /// 5.1: speaking "Tamam", thinking hidden, the answer in "Kapat".
    func testStageBotSaysWhatItDoes() {
        let app = launch(["-fakeVoice", "annemi ara bugün", "-cannedDelay", "3"])
        openStage(app)
        XCTAssertTrue(waitLabel(app, "Tamam", timeout: 8), "speaking: \(seen)")
        XCTAssertTrue(waitLabel(app, nil, timeout: 8), "thinking: \(seen)")
        XCTAssertTrue(waitLabel(app, "Kapat", timeout: 15), "heard: \(seen)")
    }

    /// 5.1: typing, "Kapat" with an empty field and "Gönder" with words in it.
    func testStageBotSendsWhileTyping() {
        let app = launch(["-speechEngine", "typed"])
        openStage(app)
        XCTAssertTrue(waitLabel(app, "Kapat"), "typing, empty: \(seen)")
        sleep(1)
        app.typeText("annemi ara")
        XCTAssertTrue(waitLabel(app, "Gönder"), "typing, words: \(seen)")
    }

    /// 5.2: with Reduce Transparency the stage covers the home with the opaque veil (screenshots on and off).
    func testReduceTransparencyCoversTheHome() {
        for on in [false, true] {
            let app = launch(["-speechEngine", "typed"] + (on ? ["-reduceTransparency"] : []))
            openStage(app)
            sleep(3)
            shot("5.2_stage_\(on ? "on" : "off")", app)
            app.terminate()
        }
    }

    /// 5.3: an English app on a German-region phone writes the header date in English.
    func testDatesFollowTheAppLanguage() {
        let app = launch([], lang: ["-AppleLanguages", "(en)", "-AppleLocale", "de_DE"])
        XCTAssertTrue(el(app, "home.bot").waitForExistence(timeout: 15))
        sleep(1)
        shot("5.3_en_de", app)
        let english = ["Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday"]
        let german = ["Montag", "Dienstag", "Mittwoch", "Donnerstag", "Freitag", "Samstag", "Sonntag"]
        let texts = app.staticTexts.allElementsBoundByIndex.map(\.label).joined(separator: " | ")
        XCTAssertTrue(english.contains { texts.contains($0) }, "no English weekday: \(texts)")
        XCTAssertFalse(german.contains { texts.contains($0) }, "a German weekday: \(texts)")
    }

    /// 5.4: Ses ve dil says which language the app and the bot use (tr and en).
    func testSoundPageNamesTheLanguage() {
        for (lang, words) in [(tr, "telefonunun dilini izler"), (["-AppleLanguages", "(en)", "-AppleLocale", "en_US"], "follow your phone")] {
            let app = launch(["-open", "settings.sound"], lang: lang)
            let note = el(app, "settings.sound.appLanguage")
            XCTAssertTrue(note.waitForExistence(timeout: 15), "no language note")
            XCTAssertTrue(app.debugDescription.contains(words), "the note's words")
            shot("5.4_\(lang[1])", app)
            app.terminate()
        }
    }
}
