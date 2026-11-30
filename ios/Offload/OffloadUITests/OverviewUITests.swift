import XCTest

/// Guards the deadline overview: it opens from the strip label and closes again
/// (a full-screen ScrollView once swallowed the tap outside the card).
@MainActor
final class OverviewUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() async throws {
        continueAfterFailure = false
        app = XCUIApplication()
        // A fresh sample day at every launch (Debug): nothing left from an earlier run changes the home.
        app.launchArguments += ["-resetSample", "light"]
        app.launch()
    }

    private var label: XCUIElement { app.descendants(matching: .any)["strip.label"].firstMatch }
    private var card: XCUIElement { app.descendants(matching: .any)["overview.card"].firstMatch }

    /// Taps the strip label and waits for the overview card.
    private func openOverview() {
        XCTAssertTrue(label.waitForExistence(timeout: 10), "home strip label not found")
        label.tap()
        XCTAssertTrue(card.waitForExistence(timeout: 5), "overview card did not appear")
    }

    /// The card is gone and the home takes taps again: the label reopens the overview.
    private func assertClosedAndHomeLive() {
        let gone = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: card)
        XCTAssertEqual(XCTWaiter().wait(for: [gone], timeout: 5), .completed, "overview card still shown")
        openOverview()   // tap() fails if the label is not hittable
    }

    // The escape gesture (accessibilityAction(.escape)) is not covered: XCUITest cannot perform it,
    // and a hardware Escape key press does not reach it.
    func testOverviewClosesOnTapOutsideCard() {
        openOverview()
        // Between the status bar (a tap there means scroll-to-top) and the card's top.
        let statusBar: CGFloat = 62, top = card.frame.minY
        XCTAssertGreaterThan(top - statusBar, 20, "no room to tap above the card")
        app.coordinate(withNormalizedOffset: .zero)
            .withOffset(CGVector(dx: app.frame.midX, dy: (statusBar + top) / 2)).tap()
        assertClosedAndHomeLive()
    }

    /// The day bar scrubs: a press-hold on the first day, then a slide across three days, moves the strip's
    /// selection (the bar's value is the strip position it rests on) away from today.
    func testDayBarScrubMovesSelection() {
        let bar = app.descendants(matching: .any)["strip.bar"].firstMatch
        XCTAssertTrue(bar.waitForExistence(timeout: 10), "day bar not found")
        let before = Self.barValue(app.debugDescription)
        let day = 1.0 / 9   // the bar shows nine days
        let start = bar.coordinate(withNormalizedOffset: CGVector(dx: 0.5 * day, dy: 0.5))
        let end = bar.coordinate(withNormalizedOffset: CGVector(dx: 3.5 * day, dy: 0.5))
        start.press(forDuration: 0.8, thenDragTo: end)
        // Read the value from a full snapshot of the tree: the element query's value stayed at its first read
        // (seen on the iOS 26 simulator), while the tree showed the new one.
        var after = before
        for _ in 0..<30 where after == before {
            usleep(100_000)
            after = Self.barValue(app.debugDescription)
        }
        XCTAssertNotNil(before, "day bar has no value")
        XCTAssertNotEqual(after, before, "scrub did not move the selection")
    }

    /// The day bar's value (the strip position it rests on) in a tree dump.
    private static func barValue(_ tree: String) -> String? {
        guard let line = tree.split(separator: "\n").first(where: { $0.contains("identifier: 'strip.bar'") }),
              let r = line.range(of: "value: ") else { return nil }
        return String(line[r.upperBound...].prefix { $0.isNumber })
    }
}
