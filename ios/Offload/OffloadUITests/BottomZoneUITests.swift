import XCTest

/// VISUAL_ITEMS row 7 (D49 #4): a row in the bottom faded zone (the last 150 pt, homeFade) still takes a tap.
@MainActor
final class BottomZoneUITests: XCTestCase {
    /// The zone searched for a row centre: from 150 pt to 40 pt above the bottom; the tap lands 60 pt into the row.
    static let band: (CGFloat, CGFloat) = (150, 40)
    static let dx: CGFloat = 60
    func testRowInBottomFadeOpensItsPop() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments += ["-firstRun", "done"]; app.launchArguments += ["-resetSample", "light"]
        app.launch()
        let rows = app.descendants(matching: .any).matching(identifier: "row.plate")
        XCTAssertTrue(rows.firstMatch.waitForExistence(timeout: 10))
        let h = app.windows.firstMatch.frame.height
        // Scroll until some row's centre sits in the bottom zone, above the bot's column (left half).
        var target: XCUIElement?
        // Slow drags of 6 % with a hold at the end: each step moves the page by about the drag. A fast 87 pt drag flings
        // the page 200-320 pt and can jump the 110 pt band; it passed only while the first drag was stalled by
        // Feedback's 235 ms lazy creation on the first touch (191 pt instead of 290 pt), which a37125b removed.
        for _ in 0..<14 {
            sleep(1)
            target = rows.allElementsBoundByIndex.first { $0.exists && $0.frame.midY > h - Self.band.0 && $0.frame.midY < h - Self.band.1 }
            if target != nil { break }
            app.windows.firstMatch.coordinate(withNormalizedOffset: CGVector(dx: 0.3, dy: 0.6))
                .press(forDuration: 0.05, thenDragTo: app.windows.firstMatch.coordinate(withNormalizedOffset: CGVector(dx: 0.3, dy: 0.54)),
                       withVelocity: 150, thenHoldForDuration: 0.2)
        }
        guard let row = target else { return XCTFail("no row reached the bottom zone") }
        let y = row.frame.midY
        print("BOTTOM tapping \(row.label) at y \(y) of \(h)")
        app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: row.frame.minX + Self.dx, dy: y)).tap()
        XCTAssertTrue(app.descendants(matching: .any)["pop.talk"].waitForExistence(timeout: 4),
                      "a row at y \(Int(y)) of \(Int(h)) (bottom faded zone) did not open its pop")
    }
}
