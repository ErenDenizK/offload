import XCTest

/// The first run (docs/handoff/first_run_native.md §6.1), on the simulator with fake permissions (`-permissions`),
/// the canned agent and no key (`-cannedNoKey`). The step is read from `firstRun.probe`.
@MainActor
final class FirstRunUITests: XCTestCase {
    private let tr = ["-AppleLanguages", "(tr)", "-AppleLocale", "tr_TR"]
    private let en = ["-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
    private let canned = #"[[{"type":"tool_use","name":"add","input":{"title":"Annemi ara","day":"{{today}}","when_said":"bugün","allow_similar":true,"span":"annemi ara bugün"}},{"type":"tool_use","name":"say","input":{"text":"Bugüne koydum."}}]]"#

    private func launch(_ args: [String], _ lang: [String]) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = args + lang + ["-stillLight", "-cannedDelay", "0.5"]
        app.launch()
        return app
    }

    /// No data, no key, no stored step: the erase path (it also clears the Keychain).
    private func clean(_ lang: [String]) {
        let app = launch(["-firstRun", "done", "-removeSample", "-eraseAfter"], lang)
        sleep(6); app.terminate()
    }

    private func el(_ app: XCUIApplication, _ id: String) -> XCUIElement { app.descendants(matching: .any)[id].firstMatch }

    private func step(_ app: XCUIApplication) -> String { (el(app, "firstRun.probe").value as? String) ?? "" }

    private func waitStep(_ app: XCUIApplication, _ s: String, _ timeout: Double = 15) -> Bool {
        let end = Date().addingTimeInterval(timeout)
        while Date() < end { if step(app) == s { return true }; usleep(250_000) }
        return false
    }

    private func shot(_ name: String, _ app: XCUIApplication) {
        let a = XCTAttachment(screenshot: app.screenshot()); a.name = name; a.lifetime = .keepAlways; add(a)
    }

    private func press(_ e: XCUIElement) { e.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).press(forDuration: 0.1) }

    /// The whole run in one language: asleep, waking, the show, a name, the world, the microphone refused and skipped,
    /// a typed first sentence, the key step, a key, the row on the home.
    private func walk(_ lang: [String], _ tag: String, name: String, said: String, words: [String: String]) {
        continueAfterFailure = false
        clean(lang)
        let app = launch(["-firstRun", "intro", "-removeSample", "-permissions", "mic=refuse,speech=unknown", "-cannedAI", canned, "-cannedNoKey"], lang)
        XCTAssertTrue(el(app, "firstRun.asleep").waitForExistence(timeout: 15), "not asleep")
        XCTAssertEqual(step(app), "intro")
        shot("\(tag)_01_asleep", app)
        press(el(app, "firstRun.asleep"))
        XCTAssertTrue(el(app, "firstRun.wake").waitForExistence(timeout: 5), "no word on waking")
        shot("\(tag)_02_waking", app)
        XCTAssertTrue(el(app, "firstRun.show").waitForExistence(timeout: 8), "no show")
        sleep(2); shot("\(tag)_03_show", app)
        press(el(app, "firstRun.skip"))
        XCTAssertTrue(waitStep(app, "name"), "not at the name: \(step(app))")
        let field = el(app, "firstRun.name.field")
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        sleep(1); shot("\(tag)_04_name", app)
        field.typeText(name + "\n")
        XCTAssertTrue(waitStep(app, "world"), "not at the world: \(step(app))")
        if !el(app, "picker.name").waitForExistence(timeout: 10) {   // diagnosis of the picker-open failure
            shot("\(tag)_FAIL_picker", app)
            print("PICKFAIL step=\(step(app)) picking=\(el(app, "debug.picking").value as? String ?? "?") tree:\n\(app.debugDescription)")
            XCTFail("the picker did not open")
        }
        sleep(1)
        XCTAssertFalse(el(app, "picker.done").exists, "Tamam before a swipe")
        shot("\(tag)_05a_picker", app)
        let mid = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.45))
        mid.press(forDuration: 0.05, thenDragTo: mid.withOffset(CGVector(dx: -260, dy: 0)), withVelocity: 300, thenHoldForDuration: 1.0)
        XCTAssertTrue(el(app, "picker.done").waitForExistence(timeout: 5), "no Tamam after a swipe")
        shot("\(tag)_05b_swiped", app)
        el(app, "picker.done").tap()
        XCTAssertTrue(waitStep(app, "voice"), "not at the voice: \(step(app))")
        XCTAssertTrue(el(app, "firstRun.mic.ask").waitForExistence(timeout: 5))
        shot("\(tag)_06a_ask", app)
        press(el(app, "firstRun.mic.yes"))
        XCTAssertTrue(el(app, "firstRun.mic.denied").waitForExistence(timeout: 5), "no refusal line")
        shot("\(tag)_06c_micDenied", app)
        press(el(app, "firstRun.skipStep"))
        XCTAssertTrue(waitStep(app, "firstThing"), "not at the first thing: \(step(app))")
        XCTAssertTrue(app.staticTexts[words["first"]!].waitForExistence(timeout: 8), "no first question by the bot")
        sleep(1); shot("\(tag)_07a_home", app)
        press(el(app, "home.bot"))
        sleep(2)
        shot("\(tag)_07b_typing", app)
        app.typeText(said + "\n")
        XCTAssertTrue(waitStep(app, "key", 20), "not at the key: \(step(app))")
        XCTAssertTrue(el(app, "firstRun.key.ask").waitForExistence(timeout: 5))
        shot("\(tag)_08a_key", app)
        press(el(app, "firstRun.key.what"))
        sleep(1); shot("\(tag)_08b_what", app)
        let key = el(app, "firstRun.key.field")
        press(key)
        key.typeText("sk-ant-fake-for-tests\n")
        XCTAssertTrue(waitStep(app, "done", 25), "not done: \(step(app))")
        sleep(8)
        XCTAssertTrue(app.staticTexts[words["thing"]!].waitForExistence(timeout: 20), "the thing is not on the home")
        shot("\(tag)_09c_home", app)
        for t in words["never"]!.split(separator: "|") {
            XCTAssertFalse(app.debugDescription.contains(String(t)), "\(t) shown in \(tag)")
        }
    }

    func testFreshRunTurkish() {
        walk(tr, "tr", name: "Pamuk", said: "annemi ara bugün",
             words: ["first": "Aklında ne var?", "thing": "Annemi ara", "never": "What’s on your mind"])
    }

    func testFreshRunEnglish() {
        walk(en, "en", name: "Pip", said: "call mom annemi ara bugün",
             words: ["first": "What’s on your mind?", "thing": "Annemi ara", "never": "Aklında|Merhaba|Bana bir isim"])
    }

    func testWakesOnlyAtTouch() {
        let app = launch(["-firstRun", "intro", "-removeSample"], tr)
        XCTAssertTrue(el(app, "firstRun.asleep").waitForExistence(timeout: 15))
        sleep(10)
        XCTAssertFalse(el(app, "firstRun.wake").exists, "woke by itself")
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.15, dy: 0.15)).press(forDuration: 0.1)
        sleep(2)
        XCTAssertFalse(el(app, "firstRun.wake").exists, "a touch elsewhere woke it")
        press(el(app, "firstRun.asleep"))
        XCTAssertTrue(el(app, "firstRun.wake").waitForExistence(timeout: 5), "the touch on the bot did not wake it")
    }

    func testShowSkipResumesAtName() {
        var app = launch(["-firstRun", "intro", "-removeSample"], tr)
        press(el(app, "firstRun.asleep"))
        XCTAssertTrue(el(app, "firstRun.skip").waitForExistence(timeout: 8))
        press(el(app, "firstRun.skip"))
        XCTAssertTrue(waitStep(app, "name"))
        app.terminate()
        app = launch(["-removeSample"], tr)
        XCTAssertTrue(el(app, "firstRun.name.field").waitForExistence(timeout: 15), "did not resume at the name")
        // A blank Return: stays unnamed, the world opens.
        el(app, "firstRun.name.field").typeText("\n")
        XCTAssertTrue(waitStep(app, "world"), "a blank name did not move on")
    }

    /// From step 7 with no key: the key step; "Sonra" says the promise, closes, the run is done, the home is empty.
    func testKeyLaterHoldsWords() {
        clean(tr)
        let app = launch(["-firstRun", "firstThing", "-removeSample", "-permissions", "mic=denied,speech=denied", "-cannedAI", canned, "-cannedNoKey"], tr)
        XCTAssertTrue(el(app, "home.bot").waitForExistence(timeout: 15))
        sleep(1); press(el(app, "home.bot")); sleep(2)
        app.typeText("annemi ara bugün\n")
        XCTAssertTrue(waitStep(app, "key", 20), "not at the key: \(step(app))")
        press(el(app, "firstRun.key.later"))
        XCTAssertTrue(el(app, "firstRun.key.laterLine").waitForExistence(timeout: 5), "no promise")
        shot("tr_08e_later", app)
        XCTAssertTrue(waitStep(app, "done", 10))
        sleep(3)
        XCTAssertTrue(app.staticTexts["Olur. Söylediğin bende; anahtar gelince yerleştiririm."].waitForExistence(timeout: 5), "the promise is not by the bot")
        XCTAssertFalse(app.staticTexts["Annemi ara"].exists, "placed without a key")
        // §79: the held sentence shows as one quiet line on the home.
        let waiting = el(app, "home.waiting")
        XCTAssertTrue(waiting.waitForExistence(timeout: 5), "no waiting line")
        XCTAssertTrue(waiting.label.contains("1 söz bekliyor; bağlanınca yerleştiririm."), waiting.label)
        shot("tr_08e_home", app)
    }

    /// A rejected key: the line under the field, the field empty, the key gone, still the key step.
    func testWrongKey() {
        clean(tr)
        let app = launch(["-firstRun", "firstThing", "-removeSample", "-permissions", "mic=denied,speech=denied", "-cannedAI", canned, "-cannedNoKey", "-cannedFail", "401"], tr)
        XCTAssertTrue(el(app, "home.bot").waitForExistence(timeout: 15))
        sleep(1); press(el(app, "home.bot")); sleep(2)
        app.typeText("annemi ara bugün\n")
        XCTAssertTrue(waitStep(app, "key", 20), "not at the key: \(step(app))")
        let key = el(app, "firstRun.key.field")
        press(key); key.typeText("sk-ant-wrong\n")
        XCTAssertTrue(el(app, "firstRun.key.under").waitForExistence(timeout: 10), "no line under the field")
        XCTAssertEqual(el(app, "firstRun.key.under").label, "Anahtar kabul edilmedi.")
        shot("tr_08c_rejected", app)
        XCTAssertEqual(step(app), "key")
    }

    /// The key flag off: no key step; the first sentence is held, the run is done.
    func testKeyFlagOff() {
        clean(tr)
        let app = launch(["-firstRun", "firstThing", "-firstRunKeyStep", "NO", "-removeSample", "-permissions", "mic=denied,speech=denied",
                          "-cannedAI", canned, "-cannedNoKey"], tr)
        XCTAssertTrue(el(app, "home.bot").waitForExistence(timeout: 15))
        sleep(1); press(el(app, "home.bot")); sleep(2)
        app.typeText("annemi ara bugün\n")
        XCTAssertTrue(waitStep(app, "done", 20), "not done: \(step(app))")
        XCTAssertFalse(el(app, "firstRun.key.ask").exists, "a key step with the flag off")
    }

    /// After a finished run, "Bütün verileri sil": the bot is asleep again at once.
    func testEraseReplays() {
        let app = launch(["-firstRun", "done", "-removeSample", "-eraseAfter"], tr)
        XCTAssertTrue(el(app, "firstRun.asleep").waitForExistence(timeout: 15), "erase did not bring the first run back")
        XCTAssertEqual(step(app), "intro")
        shot("tr_11_afterErase", app)
    }

    // MARK: The five owed (brief §6.1)

    private func typeFirst(_ app: XCUIApplication, _ said: String = "annemi ara bugün") {
        XCTAssertTrue(el(app, "home.bot").waitForExistence(timeout: 15))
        sleep(1); press(el(app, "home.bot")); sleep(2)
        app.typeText(said + "\n")
    }

    /// 3.7: the check offline: the line under the field, the key kept, then failure.offline, the run done.
    func testKeyCheckOffline() {
        clean(tr)
        let app = launch(["-firstRun", "firstThing", "-removeSample", "-permissions", "mic=denied,speech=denied", "-cannedAI", canned, "-cannedNoKey", "-cannedFail", "offline"], tr)
        typeFirst(app)
        XCTAssertTrue(waitStep(app, "key", 20), "not at the key: \(step(app))")
        let key = el(app, "firstRun.key.field")
        press(key); key.typeText("sk-ant-fake-for-tests\n")
        XCTAssertTrue(el(app, "firstRun.key.under").waitForExistence(timeout: 10), "no line under the field")
        XCTAssertEqual(el(app, "firstRun.key.under").label, "Şu an bağlanamadım; sonra yeniden deneyebilirsin.")
        shot("tr_08d_checkOffline", app)
        XCTAssertTrue(waitStep(app, "done", 15), "not done: \(step(app))")
        XCTAssertFalse(app.staticTexts["Annemi ara"].exists, "placed while offline")
    }

    /// 3.4 with a key: offline on the first sentence: no key step, the words held, the run done.
    func testFirstSentenceOfflineWithKey() {
        clean(tr)
        let app = launch(["-firstRun", "firstThing", "-removeSample", "-permissions", "mic=denied,speech=denied", "-cannedAI", canned, "-cannedFail", "offline"], tr)
        typeFirst(app)
        XCTAssertTrue(waitStep(app, "done", 20), "not done: \(step(app))")
        XCTAssertFalse(el(app, "firstRun.key.ask").exists, "a key step with a key")
        XCTAssertFalse(app.staticTexts["Annemi ara"].exists, "placed while offline")
        shot("tr_07_offlineWithKey", app)
    }

    /// Step 4: a name moves on to the world; a relaunch at step 4 is an empty line (3.8: stored only on Return), and a
    /// blank Return there moves on too. Settings › Bot shows the name given.
    func testNameStoredOrBlank() {
        clean(tr)
        var app = launch(["-firstRun", "name", "-removeSample"], tr)
        let field = el(app, "firstRun.name.field")
        XCTAssertTrue(field.waitForExistence(timeout: 15))
        field.typeText("Pamuk\n")
        XCTAssertTrue(waitStep(app, "world"), "a name did not move on")
        app.terminate()
        app = launch(["-firstRun", "name", "-removeSample"], tr)
        XCTAssertTrue(el(app, "firstRun.name.field").waitForExistence(timeout: 15))
        el(app, "firstRun.name.field").typeText("\n")
        XCTAssertTrue(waitStep(app, "world"), "a blank name did not move on")
        app.terminate()
        // §86: the name line is back in Settings › Bot; the blank Return kept the name given before it.
        app = launch(["-firstRun", "done", "-removeSample", "-open", "settings.bot"], tr)
        XCTAssertTrue(app.textFields["settings.bot.name.field"].waitForExistence(timeout: 10), "no name in Settings")
        XCTAssertEqual(app.textFields["settings.bot.name.field"].value as? String, "Pamuk", "the name is not the one given")
    }

    /// 3.8: killed at world, voice (both granted), firstThing and key: each relaunch resumes where the table says.
    func testResumeAfterKill() {
        clean(tr)
        let perm = ["-permissions", "mic=granted,speech=granted"]
        for (s, want) in [("world", "world"), ("voice", "firstThing"), ("firstThing", "firstThing")] {
            var app = launch(["-firstRun", s, "-removeSample"] + perm, tr)
            sleep(3); app.terminate()
            app = launch(["-removeSample"] + perm, tr)
            XCTAssertTrue(waitStep(app, want, 15), "killed at \(s): resumed at \(step(app)), not \(want)")
            app.terminate()
        }
        var app = launch(["-firstRun", "firstThing", "-removeSample", "-permissions", "mic=denied,speech=denied", "-cannedAI", canned, "-cannedNoKey"], tr)
        typeFirst(app)
        XCTAssertTrue(waitStep(app, "key", 20), "not at the key: \(step(app))")
        app.terminate()
        app = launch(["-removeSample", "-permissions", "mic=denied,speech=denied", "-cannedAI", canned, "-cannedNoKey"], tr)
        XCTAssertTrue(waitStep(app, "key", 15), "killed at the key: resumed at \(step(app))")
        XCTAssertTrue(el(app, "firstRun.key.field").waitForExistence(timeout: 10), "the key step is not shown after the relaunch")
        shot("tr_08_resumedKey", app)
    }

    /// An update: his file exists and no step is stored: the home, done.
    func testUpdateSkips() {
        let app = launch(["-resetSample", "light", "-firstRun.step", ""], tr)
        XCTAssertTrue(el(app, "home.bot").waitForExistence(timeout: 15))
        XCTAssertTrue(waitStep(app, "done", 5), "an update started the first run: \(step(app))")
        XCTAssertFalse(el(app, "firstRun.asleep").exists)
    }

    // MARK: Step 6 and the speech states (brief §6.1)

    /// The microphone granted, recognition refused: its own line; "Atla" reaches step 7.
    func testRecognitionRefused() {
        clean(tr)
        let app = launch(["-firstRun", "voice", "-removeSample", "-permissions", "mic=unknown,speech=refuse"], tr)
        XCTAssertTrue(el(app, "firstRun.mic.yes").waitForExistence(timeout: 15))
        press(el(app, "firstRun.mic.yes"))
        XCTAssertTrue(el(app, "firstRun.recognition.denied").waitForExistence(timeout: 5), "no recognition line")
        XCTAssertTrue(app.staticTexts["Peki, konuşma tanıma kapalı."].exists)
        shot("tr_06d_recognitionDenied", app)
        press(el(app, "firstRun.skipStep"))
        XCTAssertTrue(waitStep(app, "firstThing"), "Atla did not reach step 7: \(step(app))")
    }

    /// "Şimdi değil", then "Bir daha dene": the permission is asked again (granted now) and the run goes on.
    func testMicNotNowThenAgain() {
        clean(tr)
        let app = launch(["-firstRun", "voice", "-removeSample", "-permissions", "mic=unknown,speech=unknown"], tr)
        XCTAssertTrue(el(app, "firstRun.mic.notNow").waitForExistence(timeout: 15))
        press(el(app, "firstRun.mic.notNow"))
        XCTAssertTrue(el(app, "firstRun.mic.denied").waitForExistence(timeout: 5), "no line after Şimdi değil")
        XCTAssertEqual(step(app), "voice")
        press(el(app, "firstRun.again"))
        XCTAssertTrue(waitStep(app, "firstThing"), "Bir daha dene did not ask again: \(step(app))")
    }

    /// Step 7 with Turkish recognition missing, then with it downloading: the note shows, typing still works, and
    /// the typed sentence reaches the key step.
    func testSpeechStatesAtFirstThing() {
        for (problem, note) in [("turkishUnsupported", "Bu telefonda bu dil için konuşma tanıma yok. Şimdilik yazabilirsin."),
                                ("downloading", "Konuşma tanıma bu telefona iniyor…")] {
            clean(tr)
            let app = launch(["-firstRun", "firstThing", "-removeSample", "-permissions", "mic=granted,speech=granted",
                              "-speechProblem", problem, "-cannedAI", canned, "-cannedNoKey"], tr)
            XCTAssertTrue(app.staticTexts[note].waitForExistence(timeout: 12), "\(problem): no note")
            shot("tr_07_\(problem)", app)
            app.typeText("annemi ara bugün\n")
            XCTAssertTrue(waitStep(app, "key", 20), "\(problem): typing did not reach the key: \(step(app))")
            app.terminate()
        }
    }
}
