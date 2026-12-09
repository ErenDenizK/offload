import XCTest

/// D64 #2: a full-screen layer covers the status bar too. With the overview or a pop open, the status-bar band
/// (above the safe area) is dimmed like the rest of the screen, as the listening stage's veil already was.
@MainActor
final class EdgeToEdgeUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() async throws {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments += ["-firstRun", "done"]; app.launchArguments += ["-resetSample", "light", "-stillLight"]
        app.launch()
    }

    /// Mean brightness (0…1) of a band of the screen, in points from the top, sampled on a grid.
    private func brightness(_ shot: XCUIScreenshot, from y0: CGFloat, to y1: CGFloat) -> Double {
        let img = shot.image, scale = img.scale
        guard let cg = img.cgImage else { return 0 }
        let w = cg.width, h = cg.height
        var px = [UInt8](repeating: 0, count: w * h * 4)
        let ctx = CGContext(data: &px, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4,
                            space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        ctx.draw(cg, in: CGRect(x: 0, y: 0, width: w, height: h))
        var sum = 0.0, n = 0
        for yp in stride(from: Int(y0 * scale), to: Int(y1 * scale), by: 3) {
            for xp in stride(from: 0, to: w, by: 7) {
                // Skip the status bar's own glyphs (time, icons): only dark-ish background pixels count.
                let i = (yp * w + xp) * 4
                let v = (Double(px[i]) + Double(px[i + 1]) + Double(px[i + 2])) / (3 * 255)
                if v < 0.8 { sum += v; n += 1 }
            }
        }
        return n == 0 ? 0 : sum / Double(n)
    }

    private func assertStatusBarDims(open: () -> Void, file: StaticString = #filePath, line: UInt = #line) {
        let label = app.descendants(matching: .any)["strip.label"].firstMatch
        XCTAssertTrue(label.waitForExistence(timeout: 10), "home not shown", file: file, line: line)
        sleep(1)
        let before = brightness(XCUIScreen.main.screenshot(), from: 2, to: 44)
        let below = brightness(XCUIScreen.main.screenshot(), from: 70, to: 110)
        open()
        // The overview card or the pop's talk is there, then the spring settles.
        let shown = app.descendants(matching: .any)["overview.card"].firstMatch.waitForExistence(timeout: 6)
            || app.descendants(matching: .any)["pop.talk"].firstMatch.waitForExistence(timeout: 1)
        XCTAssertTrue(shown, "neither the overview nor a pop opened", file: file, line: line)
        sleep(2)
        let shot = XCUIScreen.main.screenshot()
        let after = brightness(shot, from: 2, to: 44), belowAfter = brightness(shot, from: 70, to: 110)
        let a = XCTAttachment(screenshot: shot); a.lifetime = .keepAlways; add(a)
        print("EDGE status bar \(before) -> \(after); below \(below) -> \(belowAfter)")
        // The status band darkens by about as much as the band just under it (same scrim over both).
        XCTAssertLessThan(after, before * 0.85, "the status-bar band was not dimmed", file: file, line: line)
        XCTAssertEqual(after / max(before, 0.001), belowAfter / max(below, 0.001), accuracy: 0.2,
                       "the status-bar band dims differently from the screen under it", file: file, line: line)
    }

    func testOverviewDimsStatusBar() {
        assertStatusBarDims { app.descendants(matching: .any)["strip.label"].firstMatch.tap() }
    }

    func testPopDimsStatusBar() {
        assertStatusBarDims {
            // The first deadline card on the strip (its pop), a little under the strip label.
            let label = app.descendants(matching: .any)["strip.label"].firstMatch
            app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: label.frame.minX + 60, dy: label.frame.maxY + 50)).tap()
        }
    }
}
