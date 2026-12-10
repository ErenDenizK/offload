import XCTest

/// Rung d (ios/handoff_streaming_app_side.md): the turn leaves 700 ms after his last words and is reused when the
/// silence window ends; thrown away if he goes on. Fake voice, canned answer.
@MainActor
final class RungDUITests: XCTestCase {
    private let canned = #"[[{"type":"tool_use","name":"add","input":{"title":"Annemi ara","day":"{{today}}","when_said":"bugün","allow_similar":true,"span":"annemi bugün akşam ara"}}]]"#

    private func run(_ args: [String]) -> (XCUIApplication, [Int]) {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-firstRun", "done", "-resetSample", "light", "-stillLight", "-cannedAI", canned, "-cannedDelay", "1.5",
                               "-AppleLanguages", "(tr)", "-AppleLocale", "tr_TR"] + args
        app.launch()
        let bot = app.descendants(matching: .any)["home.bot"].firstMatch
        XCTAssertTrue(bot.waitForExistence(timeout: 15))
        sleep(1)
        bot.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).press(forDuration: 0.1)
        let probe = app.descendants(matching: .any)["debug.early"].firstMatch
        var v: [Int] = []
        for _ in 0..<80 {
            usleep(250_000)
            v = (probe.value as? String ?? "").split(separator: ",").compactMap { Int($0) }
            if v.count == 4, v[3] >= 0 { break }
        }
        print("RUNGD \(args.joined(separator: " ")) -> sent,used,dropped,finishToPlacedMs = \(v) raw \(probe.value as? String ?? "nil")")
        return (app, v)
    }

    /// He stops: the early turn is used; nothing dropped.
    func testStopsAndTheEarlyTurnIsUsed() {
        let (_, v) = run(["-fakeVoice", "annemi bugün akşam ara"])
        XCTAssertEqual(Array(v.prefix(3)), [1, 1, 0])
    }

    /// He pauses 1 s mid-sentence and goes on: the first early turn is dropped, the whole sentence is placed once.
    func testGoesOnAndTheFirstEarlyTurnIsDropped() {
        let (app, v) = run(["-fakeVoice", "annemi bugün akşam ara", "-fakeVoiceMore", "ve sonra süt al", "-fakeVoiceGap", "1"])
        XCTAssertEqual(Array(v.prefix(3)), [2, 1, 1])
        XCTAssertTrue(app.debugDescription.contains("annemi bugün akşam ara ve sonra süt al"), "not the whole sentence")
        sleep(6)
        XCTAssertEqual(app.staticTexts.matching(NSPredicate(format: "label == %@", "Annemi ara")).count <= 2, true)
    }

    /// The comparison: the same turn without sending early.
    func testWithoutEarlyForTheTiming() {
        let (_, v) = run(["-fakeVoice", "annemi bugün akşam ara", "-noEarly"])
        XCTAssertEqual(Array(v.prefix(3)), [0, 0, 0])
    }
}
