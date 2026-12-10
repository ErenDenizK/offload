import XCTest

/// Round 6's thinking state (`-thinkingProps`) on a canned turn whose answer comes after THINK_DELAY seconds. The
/// recording is made outside (simctl recordVideo); this test only drives the turn and waits past the exit.
@MainActor
final class ThinkingUITests: XCTestCase {
    func testThinkingCase() {
        let env = ProcessInfo.processInfo.environment
        let delay = env["THINK_DELAY"] ?? "2.2", extra = (env["THINK_ARGS"] ?? "").split(separator: " ").map(String.init)
        let canned = #"[[{"type":"tool_use","name":"add","input":{"title":"Annemi ara","day":"{{today}}","when_said":"bugün","allow_similar":true,"span":"annemi ara bugün"}},{"type":"tool_use","name":"say","input":{"text":"Bugüne koydum."}}]]"#
        let app = XCUIApplication()
        app.launchArguments = ["-firstRun", "done", "-stillLight", "-world", "stone", "-AppleLanguages", "(tr)", "-AppleLocale", "tr_TR",
                               "-resetSample", "light", "-thinkingProps", "-thinkingClock", "-cannedAI", canned, "-cannedDelay", delay,
                               "-autoSay", "annemi ara bugün"] + extra
        app.launch()
        // Frames for the report (THINK_OUT): one shot after another from the moment the stage thinks until 3 s past
        // the answer; each carries the wait's own clock on screen (-thinkingClock).
        let out = env["THINK_OUT"]
        if let out { try? FileManager.default.createDirectory(atPath: out, withIntermediateDirectories: true) }
        let row = app.staticTexts["Annemi ara"]
        var n = 0, after: Date?
        let deadline = Date().addingTimeInterval(40)
        while Date() < deadline {
            if let out { try? app.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: "\(out)/\(String(format: "%03d", n)).png")); n += 1 }
            if after == nil, row.exists { after = Date() }
            if let a = after, Date().timeIntervalSince(a) > 3 { break }
            if out == nil { Thread.sleep(forTimeInterval: 0.5) }
        }
        XCTAssertNotNil(after, "the answer did not come")
    }
}
