import XCTest

/// T91 #1: loading a sample day over his own data, the blank day, going back to his data, and "Bütün verileri sil",
/// each from Settings and each surviving a relaunch. His own data first gets a thing said in (canned talk), so the
/// paths run over real data, not a fresh install.
@MainActor
final class DataPathsUITests: XCTestCase {
    private let canned = #"[[{"type":"tool_use","name":"add","input":{"title":"Kendi şeyim","day":"{{today}}","allow_similar":true,"span":"Kendi şeyim"}},{"type":"tool_use","name":"say","input":{"text":"Ekledim."}}]]"#
    private let tr = ["-AppleLanguages", "(tr)", "-AppleLocale", "tr_TR"]

    private func launch(_ args: [String]) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-firstRun", "done"] + args + tr + ["-stillLight"]
        app.launch()
        return app
    }

    private func text(_ app: XCUIApplication, _ s: String) -> XCUIElement {
        // Any element: since §87 a row is one element (a button labelled with its title), not a static text.
        app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", s)).firstMatch
    }

    /// His thing is on his home: in today's rows, or in the waiting stack (opened to look).
    private func hasOwnThing(_ app: XCUIApplication) -> Bool {
        if text(app, "Kendi şeyim").waitForExistence(timeout: 5) { return true }
        let waiting = app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH %@", "Bekleyenler")).firstMatch   // §87: "Bekleyenler, 1"
        guard waiting.waitForExistence(timeout: 5) else { return false }
        waiting.tap()
        return text(app, "Kendi şeyim").waitForExistence(timeout: 5)
    }

    /// Settings › Geliştirici › a sample row (the developer page's list).
    private func developerTap(_ app: XCUIApplication, _ label: String) {
        let bot = app.descendants(matching: .any)["settings.ortam"].firstMatch
        XCTAssertTrue(bot.waitForExistence(timeout: 10), "settings did not open")
        sleep(1)   // settings fades in over the stage
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Geliştirici")).firstMatch
            .coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).press(forDuration: 0.1)
        let row = app.descendants(matching: .any)[label].firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 5), "no \(label) in Geliştirici")
        sleep(1)
        row.tap()
    }

    func testSampleBlankBackAndEraseOverHisOwnData() {
        continueAfterFailure = false
        // 1. His own data, with a thing said in.
        var app = launch(["-removeSample", "-cannedAI", canned, "-cannedDelay", "0.5", "-autoSay", "Kendi şeyim"])
        sleep(25)   // the canned turn places it and the tour ends (12 s was too short on a loaded Mac)
        app.terminate()
        app = launch([])
        XCTAssertTrue(hasOwnThing(app), "the talked-in thing is not in his own data")
        app.terminate()

        // 2. A sample over it, then a relaunch: the sample stays.
        app = launch(["-open", "settings"])
        developerTap(app, "sample.light")
        XCTAssertTrue(text(app, "Fizik lab raporu").waitForExistence(timeout: 10), "the light sample did not load")
        app.terminate()
        app = launch([])
        XCTAssertTrue(text(app, "Fizik lab raporu").waitForExistence(timeout: 10), "the sample did not survive a relaunch")
        app.terminate()

        // 3. The blank day, then a relaunch: the clock page stays.
        app = launch(["-open", "settings"])
        developerTap(app, "sample.blank")
        XCTAssertTrue(text(app, "· Bugün açık").waitForExistence(timeout: 10), "the blank day did not show the clock page")
        app.terminate()
        app = launch([])
        XCTAssertTrue(text(app, "· Bugün açık").waitForExistence(timeout: 10), "the blank day did not survive a relaunch")
        app.terminate()

        // 4. Back to his own data: his thing is there again, and after a relaunch.
        app = launch(["-open", "settings"])
        developerTap(app, "sample.remove")
        XCTAssertTrue(hasOwnThing(app), "his own thing did not come back")
        app.terminate()
        app = launch([])
        XCTAssertTrue(hasOwnThing(app), "his own thing is gone after a relaunch")
        app.terminate()

        // 5. Erase everything from Verin, then a relaunch: nothing of his is left.
        app = launch(["-open", "settings.data"])
        sleep(1)
        let erase = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Bütün verileri sil")).firstMatch
        XCTAssertTrue(erase.waitForExistence(timeout: 10), "Verin did not open")
        erase.tap()
        let hold = app.descendants(matching: .any).matching(NSPredicate(format: "label == %@", "Silmek için basılı tut")).firstMatch
        XCTAssertTrue(hold.waitForExistence(timeout: 5), "no hold to erase")
        hold.press(forDuration: 2.2)
        // From a tree snapshot (an element query's state can lag on the iOS 26 simulator, as OverviewUITests notes).
        var cleared = false
        for _ in 0..<30 where !cleared {
            cleared = !app.debugDescription.contains("'Bekleyenler") && !app.debugDescription.contains("Kendi şeyim")
            if !cleared { usleep(200_000) }
        }
        XCTAssertTrue(cleared, "his things are still there after erase")
        app.terminate()
        app = launch([])
        sleep(3)
        XCTAssertFalse(hasOwnThing(app), "his thing came back after erase and a relaunch")
        XCTAssertFalse(text(app, "Fizik lab raporu").exists, "a sample came back after erase and a relaunch")
    }

    /// W2 (§69): erase while a turn is in flight: the slow answer (8 s) comes after the erase and places nothing, and
    /// a relaunch shows nothing either.
    func testEraseWithATurnInFlightLeavesNothing() {
        let slow = #"[[{"type":"tool_use","name":"add","input":{"title":"Silme denemesi","day":"{{today}}","allow_similar":true,"span":"silme denemesi"}},{"type":"tool_use","name":"say","input":{"text":"Ekledim."}}]]"#
        var app = launch(["-removeSample", "-cannedAI", slow, "-cannedDelay", "8", "-autoSay", "silme denemesi", "-eraseAfter"])
        sleep(14)   // the words at 2 s, the erase at 3 s, the answer due at ~10 s
        let a = XCTAttachment(screenshot: app.screenshot()); a.name = "W2_after_answer"; a.lifetime = .keepAlways; add(a)
        XCTAssertFalse(text(app, "Silme denemesi").exists, "the late answer placed its thing after the erase")
        app.terminate()
        app = launch([])
        XCTAssertTrue(app.descendants(matching: .any)["home.bot"].firstMatch.waitForExistence(timeout: 15), "no home")
        sleep(2)
        XCTAssertFalse(text(app, "Silme denemesi").exists, "the thing came back after a relaunch")
        let waiting = app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH %@", "Bekleyenler")).firstMatch   // §87: "Bekleyenler, 1"
        if waiting.exists { waiting.tap(); sleep(1); XCTAssertFalse(text(app, "Silme denemesi").exists, "the thing waits after a relaunch") }
    }

    /// W3: an unreadable snapshot is kept aside and the app starts empty.
    func testUnreadableFileIsKeptAside() {
        let app = launch(["-removeSample", "-corruptSnapshot"])
        XCTAssertTrue(app.descendants(matching: .any)["home.bot"].firstMatch.waitForExistence(timeout: 15), "the app did not start")
        let aside = app.descendants(matching: .any)["debug.aside"].firstMatch
        XCTAssertTrue(aside.waitForExistence(timeout: 5))
        let name = aside.value as? String ?? ""
        XCTAssertTrue(name.hasPrefix("snapshot-unreadable-") && name.hasSuffix(".json"), "no file kept aside: '\(name)'")
        let a = XCTAttachment(screenshot: app.screenshot()); a.name = "W3_started"; a.lifetime = .keepAlways; add(a)
    }

    /// Queue 13: a full disk. A thing said and saved; then saves fail: the calm line shows once; after a relaunch the
    /// saved thing is still there (the store writes atomically; the failed write lost nothing already saved).
    func testFullDiskTellsHimAndLosesNothingSaved() {
        let second = #"[[{"type":"tool_use","name":"add","input":{"title":"Dolu disk denemesi","day":"{{today}}","allow_similar":true,"span":"dolu disk denemesi"}},{"type":"tool_use","name":"say","input":{"text":"Ekledim."}}]]"#
        var app = launch(["-removeSample", "-cannedAI", canned, "-cannedDelay", "0.5", "-autoSay", "Kendi şeyim"])
        XCTAssertTrue(text(app, "Kendi şeyim").waitForExistence(timeout: 20), "the first thing was not placed")
        sleep(3); app.terminate()
        app = launch(["-cannedAI", second, "-cannedDelay", "0.5", "-autoSay", "dolu disk denemesi", "-failSave"])
        let line = text(app, "Kaydedemedim; yer kalmamış olabilir.")
        XCTAssertTrue(text(app, "Dolu disk denemesi").waitForExistence(timeout: 25), "the second thing was not placed")
        sleep(4)   // after the tour: the turn's own line must not hide that it was not saved
        XCTAssertTrue(line.waitForExistence(timeout: 10), "no line about the failed save after the turn")
        let a = XCTAttachment(screenshot: app.screenshot()); a.name = "Q13_full_disk"; a.lifetime = .keepAlways; add(a)
        app.terminate()
        app = launch([])
        XCTAssertTrue(app.descendants(matching: .any)["home.bot"].firstMatch.waitForExistence(timeout: 15), "no home")
        XCTAssertTrue(hasOwnThing(app), "the thing saved before the full disk is gone")
    }

    /// Queue 13: the export holds his things and his waiting words, nothing else: no cost log, no trace, no line,
    /// no key (a fake key is stored first and a turn made, so there is a trace and a cost to leave out).
    func testExportHoldsHisThingsOnly() {
        var app = launch(["-open", "settings.key"])
        let field = app.secureTextFields["settings.key.field"]
        XCTAssertTrue(field.waitForExistence(timeout: 10), "no key field")
        field.tap(); field.typeText("sk-ant-fake-for-export-test\n")
        sleep(2); app.terminate()
        app = launch(["-removeSample", "-cannedAI", canned, "-cannedDelay", "0.5", "-autoSay", "Kendi şeyim", "-exportProbe", "Kendi şeyim"])
        XCTAssertTrue(text(app, "Kendi şeyim").waitForExistence(timeout: 20), "the thing was not placed")
        sleep(3)
        let v = app.descendants(matching: .any)["debug.export"].firstMatch.value as? String ?? ""
        print("EXPORT \(v)")
        XCTAssertEqual(v, "keys=queue,state key=0 title=1", "the export holds more than his things, or not them")
        app.terminate()
        app = launch(["-open", "settings.key"])   // leave the simulator without a key for the other tests
        let remove = app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH %@", "Anahtarı sil")).firstMatch
        if remove.waitForExistence(timeout: 5) { remove.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).press(forDuration: 0.1) }
    }
}
