import Testing
import SwiftUI
import UIKit
@testable import Deadbolt

@Suite("Theme contrast")
struct ContrastTests {
    @Test("Known WCAG reference values")
    func reference() {
        #expect(abs(Contrast.ratio(0x000000, 0xFFFFFF) - 21) < 0.01)
        #expect(abs(Contrast.ratio(0x777777, 0xFFFFFF) - 4.48) < 0.02)
    }

    @Test("Every body-text pair passes 4.5:1", arguments: Contrast.textPairs.map(\.name))
    func textPairs(name: String) throws {
        let pair = try #require(Contrast.textPairs.first { $0.name == name })
        let ratio = Contrast.ratio(pair.fg, pair.bg)
        #expect(ratio >= 4.5, "\(name) is \(ratio):1")
    }

    @Test("Every UI-part pair passes 3:1", arguments: Contrast.uiPairs.map(\.name))
    func uiPairs(name: String) throws {
        let pair = try #require(Contrast.uiPairs.first { $0.name == name })
        let ratio = Contrast.ratio(pair.fg, pair.bg)
        #expect(ratio >= 3.0, "\(name) is \(ratio):1")
    }
}

@Suite("Fonts")
@MainActor
struct FontTests {
    @Test("All bundled faces register under their PostScript names", arguments: DeadboltFontFace.allCases)
    func registered(face: DeadboltFontFace) {
        DeadboltFontFace.registerAll()
        #expect(UIFont(name: face.rawValue, size: 12) != nil, "\(face.rawValue) did not load")
    }
}

@Suite("Countdown formatting")
struct CountdownFormatTests {
    @Test func minutesAndSeconds() {
        #expect(CountdownFormat.flapString(seconds: 45 * 60) == "45:00")
        #expect(CountdownFormat.flapString(seconds: 61) == "01:01")
        #expect(CountdownFormat.flapString(seconds: 0) == "00:00")
    }

    @Test func pastAnHour() {
        #expect(CountdownFormat.flapString(seconds: 90 * 60) == "1:30:00")
    }

    @Test func neverNegative() {
        #expect(CountdownFormat.flapString(seconds: -5) == "00:00")
    }

    @Test func spoken() {
        #expect(CountdownFormat.spoken(seconds: 44 * 60 + 12) == "44 minutes, 12 seconds left")
        #expect(CountdownFormat.spoken(seconds: 3601) == "1 hour, 0 minutes, 1 second left")
    }
}

@Suite("Split-flap layout")
struct SplitFlapLayoutTests {
    @Test("Fit-to-width never overflows")
    func fits() {
        for width in stride(from: 200.0, through: 440.0, by: 20.0) {
            let h = SplitFlapDisplay.cellHeight(fitting: "00:00", width: width)
            #expect(SplitFlapDisplay.width(for: "00:00", cellHeight: h) <= width + 0.5)
        }
    }
}

@Suite("Index card tilt")
struct IndexCardTiltTests {
    @Test("Tilt stays within ±1.5° and is stable per seed")
    func bounded() {
        for seed in -50...50 {
            let a = IndexCard<EmptyView>.rotation(for: seed).degrees
            #expect(abs(a) <= 1.5 + 1e-9) // Angle stores radians: allow round-off
            #expect(a == IndexCard<EmptyView>.rotation(for: seed).degrees)
        }
    }
}
