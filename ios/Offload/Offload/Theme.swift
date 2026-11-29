import SwiftUI
import OffloadCore

/// Tokens from sketches/iskelet/themes/kil.js ("Kil", palette "Erik ve kayısı"). Plain for the
/// slice: colours, the two row type sizes, radii and the spring family. No light, grain or marks yet.
enum Theme {
    // Palette.
    static let deep = Color(hex: 0x0F0A11)
    static let mid = Color(hex: 0x2B1E2C)
    static let top = Color(hex: 0x5C3651)
    static let ink = Color(hex: 0x1B151D)
    static let surface = Color(hex: 0x2E2531)
    static let surface2 = Color(hex: 0x2A2130)
    static let fg = Color(hex: 0xF7EEE4)
    static let fg2 = Color(hex: 0xDDD0D4)
    static let fg3 = Color(hex: 0xAD9FAE)
    static let fg4 = Color(hex: 0x857889)
    static let on = Color(hex: 0x2D2030)
    static let accent = Color(hex: 0xF4B08E)
    /// The pop's choice parts (cream clay).
    static let cream = Color(hex: 0xEFE4D5)
    static let scrim = Color(hex: 0x0F0A11).opacity(0.42)

    /// The area gives the colour (core.js AREAS → kil.js tags).
    static func color(_ area: Area) -> Color {
        switch area {
        case .school: return Color(hex: 0xC8ACEF)   // lilac
        case .official: return Color(hex: 0xEFD28D) // butter
        case .home: return Color(hex: 0xEBA2AD)     // rose
        case .work: return Color(hex: 0xA9C4EC)     // sky
        case .myself: return Color(hex: 0xE3C8A3)   // sand
        case .social: return Color(hex: 0xF4B08E)   // apricot
        }
    }

    /// The room: plum at the top, deep at the bottom.
    static let background = LinearGradient(stops: [.init(color: top, location: 0), .init(color: mid, location: 0.45), .init(color: deep, location: 1)],
                                           startPoint: .top, endPoint: .bottom)

    // Type: rows use two sizes, 16 and 13.5.
    static let micro = Font.system(size: 11.5, weight: .medium, design: .rounded)
    static let small = Font.system(size: 13.5, weight: .medium, design: .rounded)
    static let body = Font.system(size: 16, weight: .medium, design: .rounded)
    static let strong = Font.system(size: 16, weight: .semibold, design: .rounded)
    static let lead = Font.system(size: 20, weight: .semibold, design: .rounded)
    static let display = Font.system(size: 31, weight: .bold, design: .rounded)
    static let lyric = Font.system(size: 30, weight: .semibold, design: .rounded)

    // Radii and spacing.
    static let rThing: CGFloat = 18
    static let rPop: CGFloat = 26
    static let rJoin: CGFloat = 5
    static let gutter: CGFloat = 16

    // Springs (core.js SPRINGS: duration, bounce). SwiftUI springs keep velocity when retargeted,
    // so every motion is interruptible.
    static let pop = Animation.spring(duration: 0.38, bounce: 0.06)
    static let popClose = Animation.spring(duration: 0.30, bounce: 0)
    static let stack = Animation.spring(duration: 0.42, bounce: 0.04)
    static let scene = Animation.spring(duration: 0.48, bounce: 0)
    static let quick = Animation.spring(duration: 0.24, bounce: 0)

    /// Reduce Motion: the same change, without travel.
    static func motion(_ a: Animation, reduce: Bool) -> Animation { reduce ? .easeInOut(duration: 0.2) : a }
}

extension Color {
    init(hex: UInt32) {
        self.init(red: Double((hex >> 16) & 0xFF) / 255, green: Double((hex >> 8) & 0xFF) / 255, blue: Double(hex & 0xFF) / 255)
    }
}
