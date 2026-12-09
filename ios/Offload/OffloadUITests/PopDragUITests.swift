import XCTest

/// D81 A: a drag on an open deadline pop (on its card, on the scrim) must not move the pop or the home behind it
/// (prototype: the home behind a pop does not scroll; a drag on the pop does nothing).
@MainActor
final class PopDragUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() async throws {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments += ["-firstRun", "done"]; app.launchArguments += ["-resetSample", "light", "-stillLight"]
        app.launch()
    }

    private func el(_ id: String) -> XCUIElement { app.descendants(matching: .any)[id].firstMatch }

    /// Opens the first deadline card's pop and returns the place the card was tapped.
    private func openCardPop() -> XCUICoordinate {
        let card = el("strip.card")
        XCTAssertTrue(card.waitForExistence(timeout: 10), "no deadline card")
        sleep(1)
        let at = card.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        at.tap()
        XCTAssertTrue(el("pop.talk").waitForExistence(timeout: 5), "the pop did not open")
        sleep(2)   // the flight, the sentence and the options
        return at
    }

    private func check(drag from: XCUICoordinate, dy: CGFloat, label: String) {
        let talk = el("pop.talk"), strip = el("strip.label")
        let t0 = talk.frame, s0 = strip.frame
        // Slow, with a hold at the end: what a finger does (a glitch shows while the finger is down).
        from.press(forDuration: 0.05, thenDragTo: from.withOffset(CGVector(dx: 0, dy: dy)), withVelocity: 300, thenHoldForDuration: 0.5)
        sleep(1)
        XCTAssertTrue(talk.exists, "\(label): the pop closed")
        XCTAssertEqual(talk.frame.minY, t0.minY, accuracy: 1, "\(label): the pop moved")
        XCTAssertEqual(strip.frame.minY, s0.minY, accuracy: 1, "\(label): the home behind the pop scrolled")
    }

    func testDragOnCardDoesNothing() {
        _ = openCardPop()
        // The pop's card sits just above the talk (Tokens.Gap.Pop.cardToTalk); the options are the talk's lower part.
        let t = el("pop.talk").frame
        let top = app.coordinate(withNormalizedOffset: .zero)
        let card = top.withOffset(CGVector(dx: t.midX, dy: t.minY - 24))
        let options = top.withOffset(CGVector(dx: t.midX, dy: t.maxY - 60))
        check(drag: card, dy: 220, label: "down on the card")
        check(drag: card, dy: -220, label: "up on the card")
        check(drag: options, dy: -220, label: "up on the options")
        check(drag: options, dy: 150, label: "down on the options")
    }

    func testDragOnScrimDoesNothing() {
        _ = openCardPop()
        let low = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.85))
        check(drag: low, dy: -250, label: "up on the scrim")
        check(drag: low.withOffset(CGVector(dx: 0, dy: -250)), dy: 250, label: "down on the scrim")
    }

    /// A sideways swipe on the pop's card must not slide the strip behind it (its pan is a UIKit recognizer).
    func testSidewaysSwipeOnCardLeavesStrip() {
        _ = openCardPop()
        let before = Self.barValue(app.debugDescription)
        let t = el("pop.talk").frame
        let card = app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: t.midX + 80, dy: t.minY - 24))
        card.press(forDuration: 0.05, thenDragTo: card.withOffset(CGVector(dx: -220, dy: 30)), withVelocity: 600, thenHoldForDuration: 0.3)
        sleep(1)
        XCTAssertNotNil(before, "day bar has no value")
        XCTAssertEqual(Self.barValue(app.debugDescription), before, "the strip behind the pop slid")
        XCTAssertTrue(el("pop.talk").exists, "the pop closed")
    }

    /// A drag that starts while the pop is still opening (the finger comes down again on the card's old place).
    func testDragWhileOpening() {
        let card = el("strip.card"), strip = el("strip.label")
        XCTAssertTrue(card.waitForExistence(timeout: 10), "no deadline card")
        sleep(1)
        let s0 = strip.frame
        let at = card.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        at.tap()
        at.press(forDuration: 0.02, thenDragTo: at.withOffset(CGVector(dx: 0, dy: -200)), withVelocity: 800, thenHoldForDuration: 0.2)
        sleep(2)
        XCTAssertTrue(el("pop.talk").exists, "the pop closed")
        XCTAssertEqual(strip.frame.minY, s0.minY, accuracy: 1, "the home behind the pop scrolled")
    }

    /// A tap on the pop's own card does not close it (only the scrim around it does).
    func testTapOnCardKeepsPop() {
        _ = openCardPop()
        let t = el("pop.talk").frame
        app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: t.midX, dy: t.minY - 24)).tap()
        sleep(1)
        XCTAssertTrue(el("pop.talk").exists, "a tap on the card closed the pop")
    }

    private static func barValue(_ tree: String) -> String? {
        guard let line = tree.split(separator: "\n").first(where: { $0.contains("identifier: 'strip.bar'") }),
              let r = line.range(of: "value: ") else { return nil }
        return String(line[r.upperBound...].prefix { $0.isNumber })
    }
}
