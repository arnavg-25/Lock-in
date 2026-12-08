import CoreText
import SwiftUI

/// The three bundled OFL faces (static instances cut by tools/make_fonts.py).
///
/// - Fraunces: the serif with personality, for headings and stamped plates.
/// - Instrument Sans: the clean grotesk for body and controls.
/// - JetBrains Mono: timers, counts and every number that is a measurement.
enum DeadboltFontFace: String, CaseIterable {
    case serifSemiBold = "FrauncesDeadbolt-SemiBold"
    case serifBlack = "FrauncesDeadbolt-Black"
    case sansRegular = "InstrumentSansDeadbolt-Regular"
    case sansMedium = "InstrumentSansDeadbolt-Medium"
    case sansSemiBold = "InstrumentSansDeadbolt-SemiBold"
    case monoMedium = "JetBrainsMonoDeadbolt-Medium"
    case monoExtraBold = "JetBrainsMonoDeadbolt-ExtraBold"

    /// Registers every bundled face for this process. Called once at launch;
    /// runtime registration means no UIAppFonts list to keep in sync.
    static func registerAll(in bundle: Bundle = .main) {
        for face in allCases {
            guard let url = bundle.url(forResource: face.rawValue, withExtension: "ttf") else {
                assertionFailure("Missing font file \(face.rawValue).ttf")
                continue
            }
            var error: Unmanaged<CFError>?
            if !CTFontManagerRegisterFontsForURL(url as CFURL, .process, &error) {
                // Already registered (e.g. tests + app in one process) is fine.
                error?.release()
            }
        }
    }
}

extension Font {
    private static func face(_ f: DeadboltFontFace, _ size: CGFloat, _ style: Font.TextStyle) -> Font {
        .custom(f.rawValue, size: size, relativeTo: style)
    }

    // MARK: Serif (Fraunces)

    /// Stamped plates and the one big word on a screen.
    static let dbDisplay = face(.serifBlack, 40, .largeTitle)
    /// Screen titles.
    static let dbTitle = face(.serifSemiBold, 30, .title)
    /// Section headings.
    static let dbHeading = face(.serifSemiBold, 22, .title3)

    // MARK: Sans (Instrument Sans)

    static let dbBody = face(.sansRegular, 17, .body)
    static let dbBodyStrong = face(.sansSemiBold, 17, .body)
    static let dbCallout = face(.sansRegular, 15, .callout)
    static let dbButton = face(.sansSemiBold, 17, .headline)
    static let dbCaption = face(.sansMedium, 13, .caption)
    /// Small all-caps labels (tracking applied by `.dbLabelStyle()`).
    static let dbLabel = face(.sansSemiBold, 12, .caption)

    // MARK: Mono (JetBrains Mono)

    static let dbMono = face(.monoMedium, 15, .body)
    static let dbMonoStrong = face(.monoExtraBold, 17, .headline)
    static let dbMonoCaption = face(.monoMedium, 12, .caption)

    /// Fixed-size mono for big counters that size themselves to the screen
    /// (the split-flap countdown). Not Dynamic-Type scaled on purpose: it is
    /// already the largest thing on screen and is laid out from the width.
    static func dbCounter(size: CGFloat) -> Font {
        .custom(DeadboltFontFace.monoExtraBold.rawValue, fixedSize: size)
    }
}

extension View {
    /// Card-catalog label: small caps-ish grotesk, tracked out.
    func dbLabelStyle() -> some View {
        self.font(.dbLabel)
            .textCase(.uppercase)
            .tracking(1.4)
    }
}
