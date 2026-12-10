import Foundation

/// WCAG 2.x contrast math on raw palette hex values. Pure, so it is unit-tested
/// against every text/background pair the app actually uses.
enum Contrast {
    static func relativeLuminance(_ hex: UInt32) -> Double {
        func channel(_ v: UInt32) -> Double {
            let c = Double(v) / 255
            return c <= 0.04045 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4)
        }
        let r = channel((hex >> 16) & 0xFF)
        let g = channel((hex >> 8) & 0xFF)
        let b = channel(hex & 0xFF)
        return 0.2126 * r + 0.7152 * g + 0.0722 * b
    }

    static func ratio(_ a: UInt32, _ b: UInt32) -> Double {
        let la = relativeLuminance(a)
        let lb = relativeLuminance(b)
        return (max(la, lb) + 0.05) / (min(la, lb) + 0.05)
    }

    /// Every (foreground, background) pair used for body-size text.
    static let textPairs: [(name: String, fg: UInt32, bg: UInt32)] = [
        ("paper on vault black", Palette.paper, Palette.vaultBlack),
        ("paper on bottleGreen", Palette.paper, Palette.bottleGreen),
        ("steel-light on vault black", Palette.steelLight, Palette.vaultBlack),
        ("steel-light on bottleGreen", Palette.steelLight, Palette.bottleGreen),
        ("verdigris on vault black", Palette.verdigris, Palette.vaultBlack),
        ("verdigris on bottleGreen", Palette.verdigris, Palette.bottleGreen),
        ("verdigris on pit", Palette.verdigris, Palette.pit),
        ("ink on paper", Palette.ink, Palette.paper),
        ("faded ink on paper", Palette.inkFaded, Palette.paper),
        ("ink on verdigris", Palette.ink, Palette.verdigris),
        ("locked red on vault black", Palette.lockedRed, Palette.vaultBlack),
        ("unlocked green on vault black", Palette.unlockedGreen, Palette.vaultBlack),
        // Light appearance
        ("day: text on ground", DayPalette.text, DayPalette.ground),
        ("day: text on fittings", DayPalette.text, DayPalette.fittings),
        ("day: secondary on ground", DayPalette.textSecondary, DayPalette.ground),
        ("day: secondary on fittings", DayPalette.textSecondary, DayPalette.fittings),
        ("day: verdigris on ground", DayPalette.verdigris, DayPalette.ground),
        ("day: verdigris on fittings", DayPalette.verdigris, DayPalette.fittings),
        ("day: paper on verdigris plate", DayPalette.paper, DayPalette.verdigris),
        ("day: ink on paper", Palette.ink, DayPalette.paper),
        ("day: faded ink on paper", Palette.inkFaded, DayPalette.paper),
        ("day: locked red on ground", DayPalette.lockedRed, DayPalette.ground),
        ("day: unlocked green on ground", DayPalette.unlockedGreen, DayPalette.ground),
    ]

    /// Non-text UI parts (borders, icons) need 3:1.
    static let uiPairs: [(name: String, fg: UInt32, bg: UInt32)] = [
        ("steel border on vault black", Palette.steel, Palette.vaultBlack),
        ("card red rule on paper", Palette.cardRed, Palette.paper),
        ("day: steel border on ground", DayPalette.steel, DayPalette.ground),
    ]
}
