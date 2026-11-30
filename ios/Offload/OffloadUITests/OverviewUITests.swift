import XCTest

/// Guards the deadline overview: it opens from the strip label and closes again
/// (a full-screen ScrollView once swallowed the tap outside the card).
@MainActor
final class OverviewUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() async throws {
        continueAfterFailure = false
        app = XCUIApplication()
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
}
