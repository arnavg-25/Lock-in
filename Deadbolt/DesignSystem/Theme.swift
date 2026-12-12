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
    /// Steel lifted well past 4.5:1 on bottle green. Secondary text on dark.
    static let steelLight: UInt32 = 0xBFC4C8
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

/// The same vault by day: a pale banking hall. Paper-toned ground, pale green
/// fittings, deep verdigris for anything that has to read as the accent.
enum DayPalette {
    static let ground: UInt32 = 0xEDE8DC
    static let fittings: UInt32 = 0xD5E3DB
    static let fittingsDeep: UInt32 = 0xC8D9CF
    static let pit: UInt32 = 0xC9D2CC
    static let pitWall: UInt32 = 0xAEB9B2
    static let paper: UInt32 = 0xFBF7EC
    static let steel: UInt32 = 0x737B81
    static let steelDark: UInt32 = 0x5B636B
    static let text: UInt32 = 0x1B1B1B
    static let textSecondary: UInt32 = 0x4C5550
    /// Verdigris darkened to read as text on the pale ground (and to carry paper text as a plate).
    static let verdigris: UInt32 = 0x2E6B5B
    static let verdigrisDeep: UInt32 = 0x1E4A3F
    static let lockedRed: UInt32 = 0xB02E33
    static let unlockedGreen: UInt32 = 0x1C7049
}

enum Theme {
    // Surfaces
    static let background = Color(day: DayPalette.ground, night: Palette.vaultBlack)
    static let surface = Color(day: DayPalette.fittings, night: Palette.bottleGreen)
    /// Fittings in shadow: the lower flap leaf.
    static let surfaceDeep = Color(day: DayPalette.fittingsDeep, night: Palette.bottleGreenDeep)
    static let recess = Color(day: DayPalette.pit, night: Palette.pit)
    /// The upper wall of a recess, in its own shadow.
    static let recessWall = Color(day: DayPalette.pitWall, night: 0x000000)
    static let paper = Color(day: DayPalette.paper, night: Palette.paper)

    // Lines
    static let border = Color(day: DayPalette.steel, night: Palette.steel)
    static let borderStrong = Color(day: DayPalette.steelDark, night: Palette.steelLight)

    // Text on the ground and fittings
    static let textPrimary = Color(day: DayPalette.text, night: Palette.paper)
    static let textSecondary = Color(day: DayPalette.textSecondary, night: Palette.steelLight)
    // Text on paper
    static let ink = Color(hex: Palette.ink)
    static let inkSecondary = Color(hex: Palette.inkFaded)

    // Accent + state
    static let verdigris = Color(day: DayPalette.verdigris, night: Palette.verdigris)
    /// Text and marks on a verdigris or red plate.
    static let onAccent = Color(day: DayPalette.paper, night: Palette.ink)
    static let verdigrisDeep = Color(day: DayPalette.verdigrisDeep, night: Palette.verdigrisDeep)
    static let locked = Color(day: DayPalette.lockedRed, night: Palette.lockedRed)
    static let lockedDeep = Color(hex: Palette.lockedRedDeep)
    static let unlocked = Color(day: DayPalette.unlockedGreen, night: Palette.unlockedGreen)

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
        static let cast = Color(uiColor: UIColor { $0.userInterfaceStyle == .light
            ? UIColor.black.withAlphaComponent(0.18) : UIColor.black.withAlphaComponent(0.55) })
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

extension Color {
    /// A colour that follows Light and Dark appearance.
    init(day: UInt32, night: UInt32) {
        self.init(uiColor: UIColor { traits in
            UIColor(Color(hex: traits.userInterfaceStyle == .light ? day : night))
        })
    }
}

/// The user's appearance choice (Settings). System follows the iPhone.
enum AppearanceChoice: String, CaseIterable, Identifiable {
    case system, light, dark
    var id: String { rawValue }
    var title: String {
        switch self {
        case .system: "Match iPhone"
        case .light: "Light"
        case .dark: "Dark"
        }
    }
    var colorScheme: ColorScheme? {
        switch self {
        case .system: nil
        case .light: .light
        case .dark: .dark
        }
    }
    static let storageKey = "appearance"

    var interfaceStyle: UIUserInterfaceStyle {
        switch self {
        case .system: .unspecified
        case .light: .light
        case .dark: .dark
        }
    }

    /// Overrides every window, so presented sheets switch live too.
    @MainActor
    static func apply(_ raw: String) {
        let style = (AppearanceChoice(rawValue: raw) ?? .system).interfaceStyle
        for scene in UIApplication.shared.connectedScenes {
            guard let windows = (scene as? UIWindowScene)?.windows else { continue }
            for window in windows { window.overrideUserInterfaceStyle = style }
        }
    }
}
