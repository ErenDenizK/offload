import XCTest

/// Batch 1 (docs/handoff/mac_batches_2026-12-09.md): no dead row in Settings, the Hakkında page, the held-words note
/// on Verin, erase resets the app's settings, Return in the key field saves, and Verin writes no export copy by being
/// looked at. Turkish, fake data and canned paths only.
@MainActor
final class SettingsBatchUITests: XCTestCase {
    private let tr = ["-AppleLanguages", "(tr)", "-AppleLocale", "tr_TR"]
    private let en = ["-AppleLanguages", "(en)", "-AppleLocale", "en_US"]

    private func launch(_ args: [String], _ lang: [String]? = nil) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-firstRun", "done"] + args + (lang ?? tr) + ["-stillLight"]
        app.launch()
        return app
    }

    private func row(_ app: XCUIApplication, _ title: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", title)).firstMatch
    }

    private func tapRow(_ app: XCUIApplication, _ title: String) {
        let r = row(app, title)
        XCTAssertTrue(r.waitForExistence(timeout: 10), "no row \(title)")
        r.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).press(forDuration: 0.1)
    }

    private func shot(_ name: String, _ app: XCUIApplication) {
        let a = XCTAttachment(screenshot: app.screenshot()); a.name = name; a.lifetime = .keepAlways; add(a)
    }

    func testRootHasNoDeadRowAndAboutOpens() {
        for (lang, leaves) in [(tr, "Telefondan ne çıkar"), (en, "What leaves the phone")] {
            // Memory is on by default in debug (§90 second addendum); with it off, as in release, there is no memory row.
            let app = launch(["-open", "settings", "-noMemory"], lang)
            XCTAssertTrue(app.descendants(matching: .any)["settings.about"].waitForExistence(timeout: 10), "no About row")
            XCTAssertFalse(row(app, "Bildiklerim").exists || row(app, "What I know").exists, "the memory row is shown with memory off")
            XCTAssertTrue(row(app, "Bildirimler").exists || row(app, "Notifications").exists, "no notifications row (reminders batch)")
            shot("settings_root_\(lang[1])", app)
            app.descendants(matching: .any)["settings.about"].firstMatch
                .coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).press(forDuration: 0.1)
            XCTAssertTrue(app.staticTexts[leaves].waitForExistence(timeout: 5), "About did not open")
            shot("settings_about_\(lang[1])", app)
            app.swipeUp(); shot("settings_about_lower_\(lang[1])", app)
            app.terminate()
        }
    }

    func testHeldWordsShowOnVerin() {
        let say = #"[[{"type":"tool_use","name":"say","input":{"text":"ok"}}]]"#
        var app = launch(["-resetSample", "light", "-cannedAI", say, "-cannedDelay", "0.5", "-cannedFail", "offline", "-autoSay", "walk"])
        sleep(12)   // the canned turn fails offline; the words are held
        app.terminate()
        app = launch(["-open", "settings.data", "-cannedAI", say, "-cannedFail", "offline"])
        XCTAssertTrue(app.descendants(matching: .any)["settings.data.held"].waitForExistence(timeout: 10), "no held-words note")
        shot("verin_held", app)
        app.terminate()
        app = launch(["-removeSample"]); sleep(3); app.terminate()
    }

    func testReturnSavesTheKeyAndLookingWritesNoExport() {
        var app = launch(["-removeExports", "-open", "settings.data"])
        let export = row(app, "Hepsini bir dosyaya al")
        XCTAssertTrue(export.waitForExistence(timeout: 10), "Verin did not open")
        app.terminate()
        app = launch(["-open", "settings.data"])
        XCTAssertTrue(export.waitForExistence(timeout: 10))
        XCTAssertEqual(app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Hepsini bir dosyaya al")).firstMatch.value as? String,
                       "no copy", "looking at Verin wrote an export copy")
        app.terminate()

        app = launch(["-open", "settings.key"])
        let field = app.secureTextFields["settings.key.field"]
        XCTAssertTrue(field.waitForExistence(timeout: 10), "no key field")
        field.tap()
        field.typeText("sk-ant-fake-for-test\n")
        XCTAssertTrue(row(app, "Sına").waitForExistence(timeout: 5), "Return did not save the key")
        tapRow(app, "Anahtarı sil")   // leave the simulator without a key for the other tests
        XCTAssertTrue(row(app, "Sına").waitForNonExistence(timeout: 5), "the key was not removed")
    }

    /// Dışa aktar does something: a tap writes the export copy and asks for the share sheet, which shows the file
    /// with its save and copy actions. (On the simulator the panel's synthetic taps and screenshots did not show the
    /// sheet; XCUITest's tap does.)
    func testExportWritesTheFileAndOpensTheShareSheet() {
        let app = launch(["-resetSample", "full", "-removeExports", "-open", "settings.data"])
        let export = row(app, "Hepsini bir dosyaya al")
        XCTAssertTrue(export.waitForExistence(timeout: 10), "Verin did not open")
        XCTAssertEqual(export.value as? String, "no copy", "a copy was in tmp before the tap")
        export.tap()
        let sheet = app.descendants(matching: .any)["ActivityListView"].firstMatch
        XCTAssertTrue(sheet.waitForExistence(timeout: 15), "the share sheet did not open")
        XCTAssertTrue(app.descendants(matching: .any).matching(NSPredicate(format: "label == %@", "Save to Files")).firstMatch.exists,
                      "the sheet offers no save to Files")
        shot("verin_share_sheet", app)
        try? XCUIScreen.main.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: NSTemporaryDirectory() + "verin_share_sheet.png"))
        app.terminate()
        // The row's value is read when Verin is drawn: a relaunch sees the copy the tap wrote, then clears it.
        let again = launch(["-open", "settings.data"])
        XCTAssertTrue(row(again, "Hepsini bir dosyaya al").waitForExistence(timeout: 10))
        XCTAssertEqual(row(again, "Hepsini bir dosyaya al").value as? String, "copy", "the tap wrote no export file")
        again.terminate()
        let clean = launch(["-removeExports", "-removeSample"]); sleep(2); clean.terminate()
    }

    func testEraseResetsTheSettings() {
        // The name reaches the agent (§86) and shows again; the talk level stays hidden, so the speech language joins it.
        var app = launch(["-open", "settings.bot"])
        let name = app.textFields["settings.bot.name.field"]
        XCTAssertTrue(name.waitForExistence(timeout: 10), "no name field")
        name.tap()
        let old = (name.value as? String).map { $0 == "Adsız" ? "" : $0 } ?? ""   // a name left by an earlier test
        name.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: old.count) + "Pamuk\n")
        let less = app.descendants(matching: .any).matching(NSPredicate(format: "label == %@", "Az")).firstMatch
        XCTAssertTrue(less.waitForExistence(timeout: 5), "no talk level")
        less.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).press(forDuration: 0.1)
        app.terminate()
        app = launch(["-open", "settings.bot"])
        XCTAssertEqual(app.textFields["settings.bot.name.field"].value as? String, "Pamuk", "the name was not stored")
        XCTAssertTrue(app.descendants(matching: .any).matching(NSPredicate(format: "label == %@", "Az")).firstMatch.isSelected, "Az was not stored")
        app.terminate()
        app = launch(["-open", "settings.sound"])
        let english = app.buttons["English"].firstMatch
        XCTAssertTrue(english.waitForExistence(timeout: 10), "no language choice")
        english.tap()
        app.terminate()
        app = launch(["-open", "settings"])
        XCTAssertTrue(row(app, "Bot").waitForExistence(timeout: 10))
        XCTAssertTrue(app.debugDescription.contains("English"), "the language was not stored")
        app.terminate()

        app = launch(["-open", "settings.data"])
        tapRow(app, "Bütün verileri sil")
        let hold = app.descendants(matching: .any).matching(NSPredicate(format: "label == %@", "Silmek için basılı tut")).firstMatch
        XCTAssertTrue(hold.waitForExistence(timeout: 5), "no hold to erase")
        hold.press(forDuration: 2.2)
        sleep(2)
        app.terminate()
        app = launch(["-open", "settings"])
        XCTAssertTrue(row(app, "Bot").waitForExistence(timeout: 10))
        XCTAssertTrue(app.debugDescription.contains("Türkçe") && !app.debugDescription.contains("English"), "the language survived erase")
        shot("settings_after_erase", app)
        app.terminate()
        app = launch(["-open", "settings.bot"])
        let after = app.textFields["settings.bot.name.field"]
        XCTAssertTrue(after.waitForExistence(timeout: 10))
        XCTAssertNotEqual(after.value as? String, "Pamuk", "the name survived erase")
        XCTAssertTrue(app.descendants(matching: .any).matching(NSPredicate(format: "label == %@", "Olağan")).firstMatch.isSelected, "the talk level survived erase")
    }
}
