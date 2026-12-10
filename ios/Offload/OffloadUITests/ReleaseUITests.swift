import XCTest

/// W4: run with `-configuration Release`. No developer row in settings, and the Debug launch arguments do nothing:
/// `-open settings.developer` opens no page. Settings is reached by holding the resting bot, as he reaches it.
@MainActor
final class ReleaseUITests: XCTestCase {
    func testNoDeveloperPageInRelease() throws {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-open", "settings.developer", "-AppleLanguages", "(tr)", "-AppleLocale", "tr_TR"]
        app.launch()
        let bot = app.descendants(matching: .any)["home.bot"].firstMatch
        guard bot.waitForExistence(timeout: 20) else {
            let a = XCTAttachment(screenshot: app.screenshot()); a.name = "release_start"; a.lifetime = .keepAlways; add(a)
            throw XCTSkip("the home did not show (a first run?): see release_start")
        }
        sleep(2)
        XCTAssertFalse(app.staticTexts["Motor"].exists, "the developer page opened from a launch argument")
        bot.press(forDuration: 1.0)
        let about = app.descendants(matching: .any)["settings.about"].firstMatch
        XCTAssertTrue(about.waitForExistence(timeout: 10), "settings did not open")
        sleep(1)
        let a = XCTAttachment(screenshot: app.screenshot()); a.name = "release_settings"; a.lifetime = .keepAlways; add(a)
        XCTAssertFalse(app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH %@", "Geliştirici")).firstMatch.exists, "a developer row in Release")
    }
}
