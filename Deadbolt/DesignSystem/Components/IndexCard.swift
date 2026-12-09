import SwiftUI

/// A 5×3 library index card: catalog paper, red header rule, faint blue
/// ruling, a little grain, and the soft shadow paper casts on steel.
///
/// The header holds a short title (course or "Front"); the ruled body holds
/// the content. Rotation is a small fixed tilt per card so a stack looks
/// handled, not generated; pass `seed` (e.g. the card's id hash) to keep it
/// stable across renders.
struct IndexCard<Content: View>: View {
    var header: String?
    var seed: Int = 0
    var tilt: Bool = true
    @ViewBuilder var content: Content

    /// ±1.5° from the seed, deterministic.
    nonisolated static func rotation(for seed: Int) -> Angle {
        var x = UInt64(bitPattern: Int64(seed)) &* 0x9E37_79B9_7F4A_7C15
        x ^= x >> 31
        let unit = Double(x % 10_000) / 10_000 // 0..<1
        return .degrees((unit * 2 - 1) * 1.5)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .firstTextBaseline) {
                if let header {
                    Text(header)
                        .dbLabelStyle()
                        .foregroundStyle(Theme.inkSecondary)
                        .lineLimit(1)
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, Theme.Space.m)
            .padding(.top, Theme.Space.s)
            .padding(.bottom, Theme.Space.xs)

            // The red header rule.
            Rectangle()
                .fill(Theme.cardHeaderRule)
                .frame(height: 1.5)

            content
                .foregroundStyle(Theme.ink)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .padding(.horizontal, Theme.Space.m)
                .padding(.vertical, Theme.Space.s)
        }
        .background(
            ZStack(alignment: .top) {
                Theme.paper
                CardRuling()
                PaperGrain(seed: seed)
            }
        )
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.tight))
        // Contact shadow + soft cast shadow: paper lying on a steel desk.
        .shadow(color: .black.opacity(0.35), radius: 1, y: 1)
        .shadow(color: Theme.Light.cast, radius: Theme.Light.castRadius, y: Theme.Light.castY)
        .rotationEffect(tilt ? Self.rotation(for: seed) : .zero)
    }
}

/// Faint blue lines under the header, spaced like a real ruled card.
private struct CardRuling: View {
    var body: some View {
        Canvas { ctx, size in
            let headerZone: CGFloat = 44
            let step: CGFloat = 24
            var y = headerZone + step
            while y < size.height - 4 {
                var line = Path()
                line.move(to: CGPoint(x: 0, y: y))
                line.addLine(to: CGPoint(x: size.width, y: y))
                ctx.stroke(line, with: .color(Theme.cardLine.opacity(0.45)), lineWidth: 0.75)
                y += step
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// Deterministic speckle so the paper is not a flat fill. Very low contrast.
struct PaperGrain: View {
    let seed: Int

    var body: some View {
        Canvas { ctx, size in
            var rng = SplitMix64(seed: UInt64(bitPattern: Int64(seed)) ^ 0xDEADB017)
            let count = Int(size.width * size.height / 90)
            for _ in 0..<count {
                let x = CGFloat(rng.nextUnit()) * size.width
                let y = CGFloat(rng.nextUnit()) * size.height
                let r = CGFloat(0.35 + rng.nextUnit() * 0.6)
                let dark = rng.nextUnit() < 0.7
                let rect = CGRect(x: x, y: y, width: r, height: r)
                ctx.fill(
                    Path(ellipseIn: rect),
                    with: .color(dark ? Theme.ink.opacity(0.07) : Color.white.opacity(0.25))
                )
            }
        }
        .drawingGroup()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// Tiny deterministic RNG for decorative texture.
struct SplitMix64 {
    private var state: UInt64
    init(seed: UInt64) { state = seed }
    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
    mutating func nextUnit() -> Double { Double(next() >> 11) / Double(1 << 53) }
}
