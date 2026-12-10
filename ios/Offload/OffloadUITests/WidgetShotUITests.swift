import XCTest

/// The widget on the simulator's home screen (ios/reports/widget_2026-12): the app writes its copy from the light
/// sample, then the home screen's own editor adds the widget (small or medium) and the screen is saved to WIDGET_OUT.
/// Needs a build with OFFLOAD_WITH_WIDGET=YES (the OffloadWithWidget scheme). WIDGET_SIZE: small or medium.
@MainActor
final class WidgetShotUITests: XCTestCase {
    private let out = ProcessInfo.processInfo.environment["WIDGET_OUT"] ?? "/private/tmp/widgetshot"
    private let size = ProcessInfo.processInfo.environment["WIDGET_SIZE"] ?? "small"
    private let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")

    func testWidgetOnHomeScreen() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-firstRun", "done", "-resetSample", "light", "-stillLight", "-botStill"] + (ProcessInfo.processInfo.environment["WIDGET_ARGS"] ?? "").split(separator: " ").map(String.init)
        app.launch()
        sleep(5)
        XCUIDevice.shared.press(.home); sleep(2)
        // Long-press an empty spot, then Edit → Add Widget.
        springboard.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.55)).press(forDuration: 1.6); sleep(2)
        func tapFirst(_ labels: [String], timeout: TimeInterval = 6) -> Bool {
            for l in labels {
                let b = springboard.buttons.matching(NSPredicate(format: "label ==[c] %@ OR label ==[c] %@", l, " " + l)).firstMatch
                if b.waitForExistence(timeout: timeout / Double(labels.count)) { b.tap(); return true }
            }
            return false
        }
        if !tapFirst(["Edit", "Düzenle"]) { dump("edit"); XCTFail("no Edit"); return }
        sleep(1)
        if !tapFirst(["Add Widget", "Widget Ekle", "Araç Takımı Ekle"]) { dump("add"); XCTFail("no Add Widget"); return }
        sleep(2)
        let search = springboard.searchFields.firstMatch
        if search.waitForExistence(timeout: 5) { search.tap(); search.typeText("Offload"); sleep(2) }
        let cell = springboard.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS[c] %@", "Offload")).allElementsBoundByIndex
            .first { $0.isHittable && $0.elementType != .searchField }
        guard let cell else { dump("cell"); XCTFail("no Offload in the gallery"); return }
        cell.tap(); sleep(2)
        if size == "medium" { springboard.swipeLeft(); sleep(1) }
        if !tapFirst(["Add Widget", "Widget Ekle", "Araç Takımı Ekle"]) { dump("addsize"); XCTFail("no Add Widget on the size page"); return }
        sleep(2)
        _ = tapFirst(["Done", "Bitti", "Tamam"], timeout: 3)
        sleep(3)
        try FileManager.default.createDirectory(atPath: out, withIntermediateDirectories: true)
        try XCUIScreen.main.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: "\(out)/home_\(size).png"))
        // A tap on the widget opens the app.
        // (its place on the first page, top left; it has no label of its own in the tree)
        springboard.coordinate(withNormalizedOffset: CGVector(dx: size == "small" ? 0.27 : 0.5, dy: 0.2)).tap()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 10), "the widget's tap opens the app")
    }

    private func dump(_ step: String) {
        try? FileManager.default.createDirectory(atPath: out, withIntermediateDirectories: true)
        try? springboard.debugDescription.write(toFile: "\(out)/tree_\(step).txt", atomically: true, encoding: .utf8)
        try? XCUIScreen.main.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: "\(out)/fail_\(step).png"))
    }
}
