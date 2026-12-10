import XCTest

/// §90 Bildiklerim on canned turns (ios/handoff_memory_app_side.md): the stage's kept line and its "Unut", the page
/// (empty, add, forget one, forget all), and the export with a fact. The build's memory flag is on by `-memory`.
/// Screenshots go to MEMORY_OUT (ios/reports/memory_2026-12).
@MainActor
final class MemoryUITests: XCTestCase {
    private let out = ProcessInfo.processInfo.environment["MEMORY_OUT"] ?? "/private/tmp/memoryshots"
    private let said = "annem Ayşe, her pazar arıyorum"
    private var keep: String {
        #"[[{"type":"tool_use","name":"keep","input":{"kind":"person","said":"annem Ayşe, her pazar arıyorum","text":"Annen Ayşe; her pazar onu arıyorsun."}}]]"#
    }

    private func launch(_ args: [String], reset: Bool = true) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-firstRun", "done", "-stillLight", "-botStill", "-world", "stone", "-AppleLanguages", "(tr)", "-AppleLocale", "tr_TR",
                               "-memory"] + (reset ? ["-resetSample", "light"] : []) + args
        app.launch()
        return app
    }
    private func el(_ app: XCUIApplication, _ id: String) -> XCUIElement { app.descendants(matching: .any)[id].firstMatch }
    private func text(_ app: XCUIApplication, _ begins: String) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH %@", begins)).firstMatch
    }
    private func save(_ name: String, _ app: XCUIApplication, settle: Double = 1.5) {
        Thread.sleep(forTimeInterval: settle)
        try? FileManager.default.createDirectory(atPath: out, withIntermediateDirectories: true)
        try? app.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: "\(out)/\(name).png"))
    }

    /// A turn that only keeps: the stage shows "Aklımda tutuyorum: …" with "Unut" (not the heard line); "Unut" takes the
    /// line and the fact away. A second keep then reaches the page.
    func testStageKeptLineAndForget() {
        var app = launch(["-cannedAI", keep, "-cannedDelay", "1", "-autoSay", said])
        let line = text(app, "Aklımda tutuyorum: Annen Ayşe")
        XCTAssertTrue(line.waitForExistence(timeout: 20), "no kept line on the stage")
        Thread.sleep(forTimeInterval: 1.5)   // past the old heard hold (it holds 6 s)
        save("stage_kept", app, settle: 0.4)
        let forget = el(app, "stage.kept.forget").exists ? el(app, "stage.kept.forget") : app.buttons["Unut"].firstMatch
        XCTAssertTrue(forget.waitForExistence(timeout: 3), "no Unut on the stage")
        forget.tap()
        XCTAssertTrue(line.waitForNonExistence(timeout: 5), "Unut left the line")
        app.terminate()

        // Kept again; then the page shows it under Kişiler.
        app = launch(["-cannedAI", keep, "-cannedDelay", "1", "-autoSay", said, "-exportProbe", "Annen Ayşe"])
        XCTAssertTrue(text(app, "Aklımda tutuyorum").waitForExistence(timeout: 20))
        sleep(4)   // the stage settles home
        let v = el(app, "debug.export").value as? String ?? ""
        print("EXPORT \(v)")
        XCTAssertTrue(v.hasPrefix("keys=knows,queue,state"), "the export lacks the kept fact: \(v)")
    }

    /// The page: empty, a fact added by hand, a refusal (an amount of money), one forgotten, then all.
    func testPageAddForgetAndForgetAll() {
        let app = launch(["-open", "settings.knows"])
        let field = el(app, "settings.knows.add.field")
        XCTAssertTrue(field.waitForExistence(timeout: 10), "no add field")
        save("page_empty", app)
        field.tap(); field.typeText("Kardeşin Can Ankara'da.\n"); sleep(1)
        field.tap(); field.typeText("Tez danışmanın Selin Hoca.\n"); sleep(1)
        XCTAssertTrue(text(app, "Kardeşin Can").waitForExistence(timeout: 5), "the added fact is not on the page")
        field.tap(); field.typeText("Kiram 15000 lira\n"); sleep(1)
        XCTAssertTrue(text(app, "Numaraları ve para").waitForExistence(timeout: 5), "no line for a refused amount")
        save("page_facts", app)
        // Forget one by a long press.
        text(app, "Kardeşin Can").press(forDuration: 1.2)
        let unut = app.buttons["Unut"].firstMatch
        XCTAssertTrue(unut.waitForExistence(timeout: 5), "no Unut in the menu")
        unut.tap()
        XCTAssertTrue(text(app, "Kardeşin Can").waitForNonExistence(timeout: 5), "the fact stayed")
        // Forget all, after the question.
        el(app, "settings.knows.forgetAll").tap()
        XCTAssertTrue(text(app, "Buradakilerin hepsini").waitForExistence(timeout: 5))
        save("page_forget_all_ask", app)
        el(app, "settings.knows.forgetAll.yes").tap()
        XCTAssertTrue(text(app, "Henüz bir şey bilmiyorum").waitForExistence(timeout: 5), "not empty after forget all")
        // His switch off: the note, and no field.
        el(app, "settings.knows.switch").tap(); sleep(1)
        XCTAssertTrue(text(app, "Kapalıyken").exists)
        XCTAssertFalse(el(app, "settings.knows.add.field").exists)
        save("page_off", app)
    }

    /// The page with its groups filled from kept turns (one canned turn keeps a person, a work and a routine).
    func testPageGroupsFromKeptTurns() {
        let three = #"[[{"type":"tool_use","name":"keep","input":{"kind":"person","said":"annem Ayşe, her pazar arıyorum","text":"Annen Ayşe; her pazar onu arıyorsun."}},{"type":"tool_use","name":"keep","input":{"kind":"work","said":"tez danışmanım Selin Hoca","text":"Tez danışmanın Selin Hoca."}},{"type":"tool_use","name":"keep","input":{"kind":"routine","said":"salı perşembe spora gidiyorum","text":"Salı ve perşembe spora gidiyorsun."}}]]"#
        var app = launch(["-cannedAI", three, "-cannedDelay", "1", "-autoSay", "annem Ayşe, her pazar arıyorum, tez danışmanım Selin Hoca, salı perşembe spora gidiyorum"])
        XCTAssertTrue(text(app, "Aklımda tutuyorum: Salı").waitForExistence(timeout: 20), "the three were not kept")
        save("stage_kept_three", app, settle: 0.4)
        sleep(4); app.terminate()
        app = launch(["-open", "settings.knows"], reset: false)
        XCTAssertTrue(text(app, "Kişiler").waitForExistence(timeout: 10), "no person group")
        XCTAssertTrue(text(app, "İşin ve okulun").exists && text(app, "Düzenin").exists, "a group is missing")
        save("page_groups", app)
        app.terminate()
        app = launch(["-open", "settings.about"], reset: false)
        XCTAssertTrue(text(app, "Bildiklerim'de aklımda tutmama").waitForExistence(timeout: 10), "no privacy line")
        app.terminate()
        app = launch(["-open", "settings.knows"], reset: false)   // leave nothing kept for the other tests
        let all = el(app, "settings.knows.forgetAll"); if all.waitForExistence(timeout: 5) { all.tap(); el(app, "settings.knows.forgetAll.yes").tap() }
    }
}
