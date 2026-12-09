import SwiftUI

/// Deadbolt's palette: a bank vault after hours. Vault black walls,
/// banker's bottle-green fixtures, polished verdigris, paper slips and cards.
///
/// Raw swatches live in `Palette` as hex so contrast can be unit-tested.
/// Views use the semantic tokens in `Theme`, never raw swatches.
enum Palette {
    static let vaultBlack: UInt32 = 0x121416
    static let bottleGreen: UInt32 = 0x1E3A2F
    static let steel: UInt32 = 0x5B636B
    static let verdigris: UInt32 = 0x7FBFAE
    static let paper: UInt32 = 0xEFE6D2
    static let ink: UInt32 = 0x1B1B1B
    static let lockedRed: UInt32 = 0xE5484D
    static let unlockedGreen: UInt32 = 0x3FB27F

    // Derived tones (still on-palette, needed for contrast-safe secondary text
    // and for the darker bed under recessed parts like flap cells).
    /// Steel lifted until it passes 4.5:1 on bottle green. Secondary text on dark.
    static let steelLight: UInt32 = 0xA9AEB3
    /// Bottle green in shadow: the lower flap leaf.
    static let bottleGreenDeep: UInt32 = 0x18302A
    /// One step below vault black: the recess inside a flap cell or wheel well.
    static let pit: UInt32 = 0x0B0C0D
    /// Darker verdigris: plate thickness, screw heads, rules on paper.
    static let verdigrisDeep: UInt32 = 0x356A5D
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
    static let surface = Color(hex: Palette.bottleGreen)
    static let recess = Color(hex: Palette.pit)
    static let paper = Color(hex: Palette.paper)

    // Lines
    static let border = Color(hex: Palette.steel)
    static let borderStrong = Color(hex: Palette.steelLight)

    // Text on dark
    static let textPrimary = Color(hex: Palette.paper)
    static let textSecondary = Color(hex: Palette.steelLight)
    // Text on paper / verdigris
    static let ink = Color(hex: Palette.ink)
    static let inkSecondary = Color(hex: Palette.inkFaded)

    // Accent + state
    static let verdigris = Color(hex: Palette.verdigris)
    static let verdigrisDeep = Color(hex: Palette.verdigrisDeep)
    static let locked = Color(hex: Palette.lockedRed)
    static let lockedDeep = Color(hex: Palette.lockedRedDeep)
    static let unlocked = Color(hex: Palette.unlockedGreen)

    // Index card ruling
    static let cardHeaderRule = Color(hex: Palette.cardRed)
    static let cardLine = Color(hex: Palette.cardBlue)

    /// Light on material. Depth comes from where light catches an edge and
    /// where an object blocks it, never from outline boxes or offset slabs.
    enum Light {
        /// The 1-pt lit top edge of a metal plate.
        static let highlight = Color.white.opacity(0.32)
        /// The lit top edge of steel (dimmer than verdigris).
        static let highlightSteel = Color.white.opacity(0.09)
        /// Plate thickness visible along the bottom edge.
        static let thickness: CGFloat = 3
        /// Soft shadow paper casts on steel.
        static let cast = Color.black.opacity(0.55)
        static let castRadius: CGFloat = 14
        static let castY: CGFloat = 10
    }

    enum Stroke {
        /// Rules and dividers.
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
        /// Machined plates (buttons, the chute).
        static let plate: CGFloat = 6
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
