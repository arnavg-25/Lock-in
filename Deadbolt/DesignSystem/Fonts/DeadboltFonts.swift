import CoreText
import SwiftUI

/// The bundled OFL faces (tools/make_fonts.py). UI copy uses the system
/// face (SF Pro), which follows Dynamic Type natively.
///
/// - Zilla Slab: stamped bank-ledger lettering. Wordmark, screen titles,
///   the words cast into verdigris. Sturdy strokes that stay legible on dark.
/// - JetBrains Mono: timers, counts and every number that is a measurement.
enum DeadboltFontFace: String, CaseIterable {
    case engravedBold = "ZillaSlab-Bold"
    case engravedSemibold = "ZillaSlab-SemiBold"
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

    // MARK: Engraved (Zilla Slab)

    /// The wordmark and the one engraved word on a screen.
    static let dbDisplay = face(.engravedBold, 40, .largeTitle)
    /// Screen titles.
    static let dbTitle = face(.engravedBold, 30, .title)
    /// Section headings and plate lettering.
    static let dbHeading = face(.engravedSemibold, 22, .title3)

    // MARK: UI (SF Pro, system)

    static let dbBody = Font.body
    static let dbBodyStrong = Font.body.weight(.semibold)
    /// A filled-in value on a form or slip (the course on the deposit slip).
    static let dbFillIn = Font.title3.weight(.semibold)
    static let dbCallout = Font.callout
    static let dbButton = Font.headline
    static let dbCaption = Font.footnote.weight(.medium)
    /// Small all-caps labels (tracking applied by `.dbLabelStyle()`).
    static let dbLabel = Font.caption.weight(.semibold)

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
    /// Card-catalog label: small caps, tracked out.
    func dbLabelStyle() -> some View {
        self.font(.dbLabel)
            .textCase(.uppercase)
            .tracking(1.4)
    }
}
