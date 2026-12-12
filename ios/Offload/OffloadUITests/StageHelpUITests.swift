import XCTest

/// Walk review W1 and W2: a missing key on the stage offers "Anahtara bak" (batch 5 wording) above "Kapat", and it opens settings on the
/// key page; a refused speech permission's line carries "Telefonun ayarlarından" as a link that opens the phone's
/// settings. Turkish, light sample, canned paths only.
@MainActor
final class StageHelpUITests: XCTestCase {
    private let tr = ["-AppleLanguages", "(tr)", "-AppleLocale", "tr_TR"]

    func testMissingKeyOpensTheKeyPage() {
        let app = XCUIApplication()
        app.launchArguments += ["-firstRun", "done"]; app.launchArguments += ["-resetSample", "light", "-stillLight", "-autoSay", "walk"] + tr
        // Canned transport with no canned key: the turn never reaches the network, and the empty keychain gives noKey.
        app.launchArguments += ["-cannedAI", #"[[{"type":"tool_use","name":"say","input":{"text":"ok"}}]]"#, "-cannedNoKey"]
        app.launch()
        let open = app.buttons["Anahtara bak"]
        XCTAssertTrue(open.waitForExistence(timeout: 25), "no key choice on the stage")
        let closes = app.buttons.matching(identifier: "Kapat").allElementsBoundByIndex   // the stage's and another one
        XCTAssertFalse(closes.isEmpty, "Kapat is gone")
        XCTAssertTrue(closes.contains { open.frame.minY < $0.frame.minY }, "the key choice is not above Kapat")
        open.tap()
        XCTAssertTrue(app.buttons["settings.back"].waitForExistence(timeout: 8), "settings did not open on a page")
        let key = app.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] %@", "anahtar")).firstMatch
        XCTAssertTrue(key.waitForExistence(timeout: 5), "the open page is not the key page")
        attach("w1_key_page", app)
    }

    func testRefusedSpeechLinksToThePhonesSettings() {
        let app = XCUIApplication()
        app.launchArguments += ["-firstRun", "done"]; app.launchArguments += ["-resetSample", "light", "-stillLight", "-speechProblem", "recognitionDenied"] + tr
        app.launch()
        let link = app.links["Telefonun ayarlarından"]
        XCTAssertTrue(link.waitForExistence(timeout: 20), "no settings link in the helper line")
        attach("w2_link", app)
        link.tap()
        let settings = XCUIApplication(bundleIdentifier: "com.apple.Preferences")
        XCTAssertTrue(settings.wait(for: .runningForeground, timeout: 10), "the phone's settings did not open")
    }

    private func attach(_ name: String, _ app: XCUIApplication) {
        let a = XCTAttachment(screenshot: app.screenshot())
        a.name = name; a.lifetime = .keepAlways; add(a)
    }
}
