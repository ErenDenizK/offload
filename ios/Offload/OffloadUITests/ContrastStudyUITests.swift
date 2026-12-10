import XCTest

/// The contrast study (docs/handoff/access_type_contrast_2026-12-10.md, part 1): per shipping world and screen, a
/// screenshot, every text element's label and frame, and the world's tones as drawn, written to CONTRAST_OUT
/// (a folder on the Mac) for ios/scripts/contrast_table.py. Measures only; fails only when a screen cannot be reached.
@MainActor
final class ContrastStudyUITests: XCTestCase {
    private let out = ProcessInfo.processInfo.environment["CONTRAST_OUT"] ?? "/private/tmp/contrast"
    /// More launch arguments for the whole run (CONTRAST_ARGS, space-separated), e.g. `-contrastStudy`.
    private let extra = (ProcessInfo.processInfo.environment["CONTRAST_ARGS"] ?? "").split(separator: " ").map(String.init)

    private func launch(_ world: String, _ args: [String]) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-firstRun", "done", "-resetSample", "light", "-stillLight", "-paletteProbe", "-world", world,
                               "-AppleLanguages", "(tr)", "-AppleLocale", "tr_TR"] + extra + args
        app.launch()
        return app
    }

    private func save(_ name: String, _ app: XCUIApplication) {
        sleep(2)
        let png = app.screenshot().pngRepresentation
        try? FileManager.default.createDirectory(atPath: out, withIntermediateDirectories: true)
        try? png.write(to: URL(fileURLWithPath: "\(out)/\(name).png"))
        let palette = app.descendants(matching: .any)["debug.palette"].firstMatch.value as? String ?? ""
        var items: [[String: Any]] = []
        for kind in [XCUIElement.ElementType.staticText, .textField, .button] {
            for e in app.descendants(matching: kind).allElementsBoundByIndex where e.exists {
                let f = e.frame, label = kind == .textField ? (e.value as? String ?? "") : e.label
                if f.width < 2 || f.height < 2 || label.isEmpty { continue }
                items.append(["kind": "\(kind.rawValue)", "label": label, "x": f.minX, "y": f.minY, "w": f.width, "h": f.height])
            }
        }
        let json: [String: Any] = ["palette": palette, "items": items, "scale": 3]
        try? JSONSerialization.data(withJSONObject: json, options: [.prettyPrinted]).write(to: URL(fileURLWithPath: "\(out)/\(name).json"))
    }

    func testMeasureScreens() {
        if let only = ProcessInfo.processInfo.environment["CONTRAST_ONLY"] {   // settings pages only, e.g. "settings.notify"
            for world in ["stone", "water"] {
                for page in only.split(separator: " ").map(String.init) {
                    let app = launch(world, ["-open", page]); sleep(2)
                    save("\(world)_\(page)", app); app.terminate()
                }
            }
            return
        }
        for world in ["stone", "water"] {
            var app = launch(world, [])
            XCTAssertTrue(app.descendants(matching: .any)["home.bot"].firstMatch.waitForExistence(timeout: 15))
            save("\(world)_home", app)
            app.descendants(matching: .any)["strip.label"].firstMatch.tap()
            save("\(world)_overview", app)
            app.terminate()
            for page in ["settings", "settings.bot", "settings.notify"] {
                app = launch(world, ["-open", page]); sleep(2)
                save("\(world)_\(page)", app)
                app.terminate()
            }
            app = launch(world, ["-speechEngine", "typed"])
            let bot = app.descendants(matching: .any)["home.bot"].firstMatch
            XCTAssertTrue(bot.waitForExistence(timeout: 15)); sleep(1)
            bot.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).press(forDuration: 0.1); sleep(2)
            app.typeText("yarın annemi ara")
            save("\(world)_stage", app)
            app.terminate()
        }
    }
}
