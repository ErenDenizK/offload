import XCTest

/// Things said in order, the app side (ios/handoff_relations_app_side.md §5), variant a. Fake things, canned turns,
/// `-relations` (the flag is off in every build). A row's join is read from its accessibility value, which carries
/// "order=above,below,earlier,later" in debug builds (RowJoin.code); a joined piece in a stack is "piece.joined".
@MainActor
final class RelationsUITests: XCTestCase {
    private let tr = ["-AppleLanguages", "(tr)", "-AppleLocale", "tr_TR"]
    private let laundry = "Çamaşırları as", market = "Markete git"

    private func launch(_ args: [String], relations: Bool = true) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-firstRun", "done", "-removeSample"] + (relations ? ["-relations"] : []) + ["-clockAt", "10:00"] + args + tr + ["-stillLight"]
        app.launch()
        return app
    }

    private func shot(_ app: XCUIApplication, _ name: String) {
        let a = XCTAttachment(screenshot: app.screenshot()); a.name = name; a.lifetime = .keepAlways; add(a)
    }

    /// One canned turn: `adds` are the add tools' inputs (as JSON objects), then "Koydum."; waits for `until` on the home.
    private func turn(_ adds: [String], said: String, until: String, relations: Bool = true) -> XCUIApplication {
        let tools = adds.map { #"{"type":"tool_use","name":"add","input":"# + $0 + "}" }
        let script = "[[" + (tools + [#"{"type":"tool_use","name":"say","input":{"text":"Koydum."}}"#]).joined(separator: ",") + "]]"
        let app = launch(["-cannedAI", script, "-cannedDelay", "0.5", "-autoSay", said], relations: relations)
        if !row(app, until).waitForExistence(timeout: 40) {
            shot(app, "never_landed_" + until)
            print("TREE-BEGIN\n" + app.debugDescription + "\nTREE-END"); let t = XCTAttachment(string: app.debugDescription); t.name = "tree_" + until; t.lifetime = .keepAlways; add(t)
            XCTFail("\(until) never landed")
        }
        sleep(3)   // the turn settles (tour, bot line)
        return app
    }

    private func row(_ app: XCUIApplication, _ title: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: "row.plate").matching(NSPredicate(format: "label BEGINSWITH %@", title)).firstMatch
    }
    private func piece(_ app: XCUIApplication, _ title: String) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH %@ AND identifier != 'row.plate' AND elementType != %d", title, XCUIElement.ElementType.staticText.rawValue)).firstMatch
    }
    private func order(_ e: XCUIElement) -> String {
        let v = (e.value as? String) ?? ""
        return v.components(separatedBy: " ").first { $0.hasPrefix("order=") } ?? "order="
    }
    /// Opens a stack by its header ("Bekleyenler, 2", "Yarın, 2") until `piece` stands below the header (the tour may
    /// have opened it already, and a closed stack's pieces sit folded in the title).
    private func open(_ app: XCUIApplication, _ stack: String, until piece: String) {
        let h = app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH %@", stack + ",")).firstMatch
        XCTAssertTrue(h.waitForExistence(timeout: 10), "no stack \(stack)")
        sleep(2)
        for _ in 0..<3 {
            let p = self.piece(app, piece)
            if p.exists, p.frame.minY >= h.frame.maxY { return }
            h.tap()
            sleep(2)
        }
        shot(app, "not_open_" + stack)
        print("TREE-BEGIN\n" + app.debugDescription + "\nTREE-END"); let t = XCTAttachment(string: app.debugDescription); t.name = "tree_open_" + stack; t.lifetime = .keepAlways; add(t)
    }

    private let laundryToday = #"{"title":"Çamaşırları as","kind":"thing","area":"home","day":"{{today}}","when_said":"bugün","allow_similar":true,"span":"Çamaşırları as"}"#
    private let marketAfter = #"{"title":"Markete git","kind":"thing","area":"home","after":"Çamaşırları as","allow_similar":true,"span":"sonra markete gidicem"}"#

    /// Clean data, then "Çamaşırları as" for today (its own turn), then the turn that adds the market after it.
    private func joinedToday() -> XCUIApplication {
        var app = launch(["-eraseAfter"])
        sleep(6); app.terminate()
        app = turn([laundryToday], said: "Bugün çamaşırları as", until: laundry)
        app.terminate()
        return turn([marketAfter], said: "Çamaşırı astıktan sonra markete gidicem", until: market)
    }

    /// (1) + (8) Both on today, the market straight under the laundry, joined; the waiting stack does not hold it; the
    /// market row is quiet (no day) and the laundry row is as it was.
    func testJoinedOnToday() {
        let app = joinedToday()
        let l = row(app, laundry), m = row(app, market)
        XCTAssertEqual(order(l), "order=below")
        XCTAssertEqual(order(m), "order=above")
        XCTAssertEqual(m.frame.minY - l.frame.maxY, 2, accuracy: 1, "not the hairline gap: \(l.frame) \(m.frame)")
        XCTAssertTrue((m.value as? String)?.contains("form=quiet") == true, "the market (no day) is not quiet: \(String(describing: m.value))")
        XCTAssertTrue((m.value as? String)?.hasPrefix("Şundan sonra: \(laundry)") == true, "no words for VoiceOver: \(String(describing: m.value))")
        XCTAssertFalse(app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH 'Bekleyenler'")).firstMatch.exists, "a waiting stack")
        shot(app, "relations_today_joined")
    }

    /// (2) Two new things in one turn, neither with a day: both wait, adjacent, joined.
    func testTwoNewThingsWaitJoined() {
        var app = launch(["-eraseAfter"])
        sleep(6); app.terminate()
        let bank = #"{"title":"Bankaya git","kind":"thing","area":"official","allow_similar":true,"span":"önce bankaya"}"#
        let cargo = #"{"title":"Kargoyu al","kind":"thing","area":"official","after":"Bankaya git","allow_similar":true,"span":"sonra kargoyu al"}"#
        let script = "[[" + [bank, cargo].map { #"{"type":"tool_use","name":"add","input":"# + $0 + "}" }.joined(separator: ",") + #",{"type":"tool_use","name":"say","input":{"text":"Koydum."}}]]"#
        app = launch(["-cannedAI", script, "-cannedDelay", "0.5", "-autoSay", "Önce bankaya gidicem sonra kargoyu alıcam"])
        sleep(12)
        open(app, "Bekleyenler", until: "Kargoyu al")
        let b = piece(app, "Bankaya git"), k = piece(app, "Kargoyu al")
        XCTAssertTrue(k.waitForExistence(timeout: 10), "no joined pieces")
        XCTAssertEqual(order(b), "order=below")
        XCTAssertEqual(order(k), "order=above")
        // A piece's element frame carries its shadow's margin: the pitch is the piece's height (48) and the hairline.
        XCTAssertEqual(k.frame.minY - b.frame.minY, 48 + 2, accuracy: 1, "not adjacent: \(b.frame) \(k.frame)")
        shot(app, "relations_waiting_joined")
    }

    /// (3) The first closes: the market joins nothing and waits.
    func testFirstClosesThenTheNextWaits() {
        let app = joinedToday()
        row(app, laundry).tap()
        let done = app.buttons["Bitti"].firstMatch
        XCTAssertTrue(done.waitForExistence(timeout: 5), "no Bitti")
        sleep(1); done.tap()
        sleep(4)
        XCTAssertFalse(row(app, market).exists, "the market is still a today row")
        open(app, "Bekleyenler", until: market)
        let m = piece(app, market)
        XCTAssertTrue(m.waitForExistence(timeout: 5), "the market is not waiting")
        XCTAssertEqual(order(m), "order=")
        shot(app, "relations_first_closed")
    }

    /// (4) The first moves to tomorrow: both leave today; tomorrow's stack holds both, the market under the laundry.
    func testFirstMovesBothLeave() {
        let app = joinedToday()
        row(app, laundry).tap()
        let notToday = app.buttons["Bugün değil"].firstMatch
        XCTAssertTrue(notToday.waitForExistence(timeout: 5), "no Bugün değil")
        sleep(1); notToday.tap()
        let tomorrow = app.buttons["Yarına"].firstMatch
        XCTAssertTrue(tomorrow.waitForExistence(timeout: 5), "no Yarına")
        sleep(1); tomorrow.tap()
        sleep(4)
        XCTAssertFalse(row(app, laundry).exists || row(app, market).exists, "still on today")
        open(app, "Yarın", until: market)
        let l = piece(app, laundry), m = piece(app, market)
        XCTAssertTrue(m.waitForExistence(timeout: 5), "not in tomorrow's stack")
        XCTAssertEqual(order(l), "order=below")
        XCTAssertEqual(order(m), "order=above")
        XCTAssertLessThan(l.frame.minY, m.frame.minY)
        shot(app, "relations_moved_tomorrow")
    }

    /// (5) Two days: the laundry today, the market for tomorrow after it.
    func testRunOverTwoDays() {
        var app = launch(["-eraseAfter"])
        sleep(6); app.terminate()
        app = turn([laundryToday], said: "Bugün çamaşırları as", until: laundry)
        app.terminate()
        let marketTomorrow = #"{"title":"Markete git","kind":"thing","area":"home","day":"{{day+1}}","when_said":"yarın","after":"Çamaşırları as","allow_similar":true,"span":"yarın da markete"}"#
        app = turn([marketTomorrow], said: "Yarın da markete gidicem", until: laundry)
        XCTAssertEqual(order(row(app, laundry)), "order=later")
        XCTAssertFalse(row(app, market).exists, "the market is on today")
        open(app, "Yarın", until: market)
        let m = app.descendants(matching: .any).matching(identifier: "piece.joined").matching(NSPredicate(format: "label BEGINSWITH %@", market)).firstMatch
        XCTAssertTrue(m.waitForExistence(timeout: 5), "tomorrow's market is not joined elsewhere")
        XCTAssertEqual(order(m), "order=earlier")
        shot(app, "relations_two_days")
    }

    /// (6) Geri al after the turn of (1): the market is gone, the laundry joins nothing.
    func testUndoTakesTheLinkBack() {
        let app = joinedToday()
        let undo = app.buttons["Geri al"].firstMatch
        XCTAssertTrue(undo.waitForExistence(timeout: 10), "no Geri al")
        undo.tap()
        sleep(4)
        XCTAssertFalse(row(app, market).exists, "the market is still there")
        XCTAssertEqual(order(row(app, laundry)), "order=")
    }

    /// (7) Off: a stored link draws no joined corner, and a turn's `after` is not applied.
    func testOffDrawsNothingAndSetsNoOrder() {
        var app = joinedToday()
        app.terminate()
        app = launch([], relations: false)
        XCTAssertTrue(row(app, laundry).waitForExistence(timeout: 10))
        XCTAssertEqual(order(row(app, laundry)), "order=")
        XCTAssertEqual(order(row(app, market)), "order=")
        shot(app, "relations_off_stored_link")
        app.terminate()
        // A turn with the flag off: the tools drop `after` (Conversation.asOffered), so with the flag back on the new
        // thing joins nothing.
        let cargo = #"{"title":"Kargoyu al","kind":"thing","area":"official","day":"{{today}}","when_said":"bugün","after":"Çamaşırları as","allow_similar":true,"span":"kargoyu alıcam"}"#
        app = turn([cargo], said: "Bugün sonra kargoyu alıcam", until: "Kargoyu al", relations: false)
        app.terminate()
        app = launch([])
        XCTAssertTrue(row(app, "Kargoyu al").waitForExistence(timeout: 10))
        XCTAssertEqual(order(row(app, "Kargoyu al")), "order=")
    }

    /// (8) A later thing with a time is drawn open, not quiet: its row keeps the time beside it.
    func testLaterThingWithATimeStaysOpen() {
        var app = launch(["-eraseAfter"])
        sleep(6); app.terminate()
        app = turn([laundryToday], said: "Bugün çamaşırları as", until: laundry)
        app.terminate()
        let timed = #"{"title":"Markete git","kind":"thing","area":"home","day":"{{today}}","time":"18:00","when_said":"18:00","after":"Çamaşırları as","allow_similar":true,"span":"markete gidicem"}"#
        app = turn([timed], said: "Sonra 18:00de markete gidicem", until: market)
        let m = row(app, market)
        XCTAssertEqual(order(m), "order=above")
        XCTAssertTrue((m.value as? String)?.contains("form=open") == true, "the later timed row is not open: \(String(describing: m.value))")
        shot(app, "relations_later_timed")
    }

    /// Screenshots for the lead (2026-12-11): a run of three on today, a run with a closed middle, a run that straddles
    /// today's rows and the picks, a run behind a work's share.
    func testScreenshotsForTheLead() {
        var app = launch(["-eraseAfter"])
        sleep(6); app.terminate()
        let food = #"{"title":"Yemek yap","kind":"thing","area":"home","after":"Markete git","allow_similar":true,"span":"yemek yap"}"#
        let market3 = #"{"title":"Markete git","kind":"thing","area":"home","after":"Çamaşırları as","allow_similar":true,"span":"markete git"}"#
        app = turn([laundryToday, market3, food], said: "Bugün çamaşırları as markete git sonra yemek yap", until: "Yemek yap")
        XCTAssertEqual(order(row(app, market)), "order=above,below")
        shot(app, "relations_lead_three_today")
        sleep(10)   // the tour is over: where the bot rests
        shot(app, "relations_lead_three_today_rest")
        // The closed middle: the market closes; the laundry and the food stay joined around it.
        row(app, market).tap()
        let done = app.buttons["Bitti"].firstMatch
        XCTAssertTrue(done.waitForExistence(timeout: 5), "no Bitti")
        sleep(1); done.tap(); sleep(4)
        XCTAssertEqual(order(row(app, "Yemek yap")), "order=above")
        shot(app, "relations_lead_closed_middle")
        app.terminate()

        // Straddle: the laundry has a time (a today row); the market after it is picked for today ("Bugüne al"), so it
        // is a pick, drawn under the laundry in today's block; "Kitap iade" stays a plain pick after the stacks.
        app = launch(["-eraseAfter"])
        sleep(6); app.terminate()
        let timedLaundry = #"{"title":"Çamaşırları as","kind":"thing","area":"home","day":"{{today}}","time":"18:00","when_said":"18:00","allow_similar":true,"span":"çamaşırları as"}"#
        let book = #"{"title":"Kitap iade","kind":"thing","area":"school","day":"{{today}}","when_said":"bugün","allow_similar":true,"span":"kitap iade"}"#
        app = turn([timedLaundry, market3, book], said: "Bugün 18:00 çamaşırları as markete git kitap iade", until: "Kitap iade")
        row(app, market).tap()
        let pick = app.buttons["Bugüne al"].firstMatch
        if pick.waitForExistence(timeout: 5) { sleep(1); pick.tap(); sleep(4) }
        XCTAssertEqual(order(row(app, market)), "order=above")
        shot(app, "relations_lead_straddle")
        app.terminate()

        // Behind a work's share: the work is pinned, the thing after it shows its earlier-elsewhere corner.
        app = launch(["-eraseAfter"])
        sleep(6); app.terminate()
        let work = #"{"title":"Dönem projesi","kind":"thing","area":"school","deadline":"{{day+3}}","deadline_said":"üç gün sonra","hours":6,"allow_similar":true,"span":"dönem projesi"}"#
        let after = #"{"title":"Hocaya gönder","kind":"thing","area":"school","after":"Dönem projesi","allow_similar":true,"span":"hocaya gönder"}"#
        app = turn([work, after], said: "Üç gün sonra dönem projesi teslim, bitirip hocaya gönderecem", until: "Hocaya gönder")
        shot(app, "relations_lead_behind_work")
    }
}
