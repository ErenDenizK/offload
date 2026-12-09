import XCTest

/// Drives a pop outcome that moves a row away (Burs formu → Yeni tarih → Yarın) with the home scrolled to its end,
/// while the app probes it (`-probeRun motion.reflow`, Documents/motion_reflow.json). Runs only from
/// ios/scripts/reflow_probe.sh (TEST_RUNNER_OFFLOAD_PROBE_RUN); the plain test run skips it.
@MainActor
final class ReflowProbeUITests: XCTestCase {
    func testMoveRowAtEndOfHome() throws {
        let env = ProcessInfo.processInfo.environment
        try XCTSkipUnless(env["OFFLOAD_PROBE_RUN"] != nil, "probe run only (ios/scripts/reflow_probe.sh)")
        let app = XCUIApplication()
        app.launchArguments += ["-firstRun", "done"]; app.launchArguments += ["-resetSample", "light", "-AppleLanguages", "(tr)", "-AppleLocale", "tr_TR",
                                "-probeRun", "motion.reflow", "-probeFor", env["OFFLOAD_PROBE_FOR"] ?? "3"]
        if let k = env["OFFLOAD_SLOW"] { app.launchArguments += ["-slowMotion", k] }
        app.launch()
        let row = app.staticTexts["Burs formu"].firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 10), "Burs formu not found")
        for _ in 0..<4 { app.swipeUp(velocity: .fast) }
        sleep(2)   // the scroll comes to rest at its end
        row.tap()
        let newDate = app.buttons["Yeni tarih"].firstMatch
        XCTAssertTrue(newDate.waitForExistence(timeout: 5), "Yeni tarih not found")
        sleep(1)
        newDate.tap()
        let tomorrow = app.buttons.matching(NSPredicate(format: "label IN %@", ["Yarına", "Yarın"])).firstMatch
        XCTAssertTrue(tomorrow.waitForExistence(timeout: 5), "Yarın not found")
        sleep(1)
        tomorrow.tap()
        sleep(UInt32(Double(env["OFFLOAD_PROBE_FOR"] ?? "3")! * Double(env["OFFLOAD_SLOW"] ?? "1")! + 2))
    }
}
