import SwiftUI

/// Deadbolt's palette: analog bank vault meets library card catalog.
///
/// Raw swatches live in `Palette` as hex so contrast can be unit-tested.
/// Views use the semantic tokens in `Theme`, never raw swatches.
enum Palette {
    static let vaultBlack: UInt32 = 0x121416
    static let gunmetal: UInt32 = 0x23272B
    static let steel: UInt32 = 0x5B636B
    static let brass: UInt32 = 0xC9A227
    static let paper: UInt32 = 0xEFE6D2
    static let ink: UInt32 = 0x1B1B1B
    static let lockedRed: UInt32 = 0xE5484D
    static let unlockedGreen: UInt32 = 0x3FB27F

    // Derived tones (still on-palette, needed for contrast-safe secondary text
    // and for the darker bed under recessed parts like flap cells).
    /// Steel lifted until it passes 4.5:1 on gunmetal. Secondary text on dark.
    static let steelLight: UInt32 = 0xA9AEB3
    /// One step below vault black: the recess inside a flap cell or wheel well.
    static let pit: UInt32 = 0x0B0C0D
    /// Darker brass for pressed states and the edge of brass plates.
    static let brassDeep: UInt32 = 0x8E7118
    /// Side of a red slab.
    static let lockedRedDeep: UInt32 = 0x8F2A2E
    /// Index-card ruling.
    static let cardRed: UInt32 = 0xC8453C
    static let cardBlue: UInt32 = 0x7FA6C9
    /// Faded ink for secondary text on paper (passes 4.5:1 on paper).
    static let inkFaded: UInt32 = 0x55504A
}

enum Theme {
    // Surfaces
    static let background = Color(hex: Palette.vaultBlack)
    static let surface = Color(hex: Palette.gunmetal)
    static let recess = Color(hex: Palette.pit)
    static let paper = Color(hex: Palette.paper)

    // Lines
    static let border = Color(hex: Palette.steel)
    static let borderStrong = Color(hex: Palette.steelLight)

    // Text on dark
    static let textPrimary = Color(hex: Palette.paper)
    static let textSecondary = Color(hex: Palette.steelLight)
    // Text on paper / brass
    static let ink = Color(hex: Palette.ink)
    static let inkSecondary = Color(hex: Palette.inkFaded)

    // Accent + state
    static let brass = Color(hex: Palette.brass)
    static let brassDeep = Color(hex: Palette.brassDeep)
    static let locked = Color(hex: Palette.lockedRed)
    static let lockedDeep = Color(hex: Palette.lockedRedDeep)
    static let unlocked = Color(hex: Palette.unlockedGreen)

    // Index card ruling
    static let cardHeaderRule = Color(hex: Palette.cardRed)
    static let cardLine = Color(hex: Palette.cardBlue)

    /// Hard, offset shadows. No blur, ever.
    enum Shadow {
        static let offset = CGSize(width: 4, height: 4)
        static let offsetSmall = CGSize(width: 2, height: 2)
        static let color = Color(hex: Palette.pit)
    }

    enum Stroke {
        /// Borders on buttons, panels and cards.
        static let hairline: CGFloat = 1
        static let regular: CGFloat = 2
        /// Line icons. One weight everywhere.
        static let icon: CGFloat = 1.75
    }

    /// 4-pt spacing scale. Tight groups, generous separation.
    enum Space {
        static let xxs: CGFloat = 4
        static let xs: CGFloat = 8
        static let s: CGFloat = 12
        static let m: CGFloat = 16
        static let l: CGFloat = 24
        static let xl: CGFloat = 32
        static let xxl: CGFloat = 48
    }

    /// Corners are machined, not pillowy.
    enum Radius {
        static let none: CGFloat = 0
        static let tight: CGFloat = 2
        static let cell: CGFloat = 3
    }
}

extension Color {
    init(hex: UInt32, opacity: Double = 1) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: opacity
        )
    }
}
