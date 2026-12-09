import XCTest

/// Guards the home's column: every row plate (open things, done wells, a work's share) is one width. A work once
/// measured its own frame and stayed at the design width, so on a wider phone its share was narrower than the rest.
/// The width is the plate's laid-out width, which Debug builds put in the row's accessibility value ("w=370").
@MainActor
final class RowWidthUITests: XCTestCase {
    func testEveryRowOnTheHomeIsOneWidth() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments += ["-firstRun", "done"]; app.launchArguments += ["-resetSample", "light"]
        app.launch()
        let rows = app.descendants(matching: .any).matching(identifier: "row.plate")
        XCTAssertTrue(rows.firstMatch.waitForExistence(timeout: 10), "no row on the home")
        sleep(1)   // the home settles (stacks, the work's measured width)
        let widths: [(String, Int)] = rows.allElementsBoundByIndex.compactMap { e in
            guard let v = e.value as? String, v.hasPrefix("w="), let w = Int(v.dropFirst(2)) else { return nil }
            return (e.label, w)
        }
        XCTAssertGreaterThan(widths.count, 2, "too few rows to compare")
        XCTAssertTrue(widths.contains { $0.0.contains("Literatür") }, "the work's share is not among the rows")
        let first = widths.first { !$0.0.contains("Literatür") }!.1
        for (label, w) in widths {
            XCTAssertEqual(w, first, "row \"\(label)\" is \(w) pt wide, others \(first)")
        }
    }
}
