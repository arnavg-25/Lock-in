import SwiftUI

/// A mechanical split-flap readout in verdigris on black.
///
/// Each character sits in its own cell. When a character changes, the old
/// top leaf falls forward and the new bottom leaf lands: two halves, one hinge.
/// Separators (":" and " ") are fixed plates, not flaps.
///
/// The display is purely visual. Pass `accessibilityText` for VoiceOver
/// ("44 minutes, 12 seconds left") since "44:12" reads badly.
struct SplitFlapDisplay: View {
    let text: String
    /// Height of one cell. Width, font and gaps derive from it.
    var cellHeight: CGFloat = 96
    var accessibilityText: String?
    /// Called when any flap lands (use for the minute click haptic).
    var onFlip: ((Int) -> Void)?

    private var characters: [Character] { Array(text) }

    var body: some View {
        HStack(spacing: cellHeight * 0.06) {
            ForEach(Array(characters.enumerated()), id: \.offset) { index, ch in
                if ch == ":" || ch == " " {
                    SeparatorPlate(character: ch, cellHeight: cellHeight)
                } else {
                    FlapCell(character: ch, cellHeight: cellHeight) {
                        onFlip?(index)
                    }
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityText ?? text)
        .accessibilityAddTraits(.updatesFrequently)
    }

    /// Width needed for `text` at a given cell height (for fit-to-width layout).
    nonisolated static func width(for text: String, cellHeight: CGFloat) -> CGFloat {
        let gap = cellHeight * 0.06
        let widths = text.map { ch -> CGFloat in
            (ch == ":" || ch == " ") ? cellHeight * 0.28 : cellHeight * FlapCell.aspect
        }
        return widths.reduce(0, +) + gap * CGFloat(max(0, text.count - 1))
    }

    /// Largest cell height whose display fits `width`.
    nonisolated static func cellHeight(fitting text: String, width: CGFloat, maxHeight: CGFloat = 140) -> CGFloat {
        let unit = Self.width(for: text, cellHeight: 1)
        return min(maxHeight, floor(width / max(unit, 0.001)))
    }
}

// MARK: - Cell

struct FlapCell: View {
    nonisolated static let aspect: CGFloat = 0.7

    let character: Character
    let cellHeight: CGFloat
    var onLand: () -> Void = {}

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var shown: Character
    @State private var previous: Character
    @State private var progress: Double = 1

    init(character: Character, cellHeight: CGFloat, onLand: @escaping () -> Void = {}) {
        self.character = character
        self.cellHeight = cellHeight
        self.onLand = onLand
        _shown = State(initialValue: character)
        _previous = State(initialValue: character)
    }

    var body: some View {
        FlapMechanism(
            current: shown,
            previous: previous,
            progress: progress,
            size: CGSize(width: cellHeight * Self.aspect, height: cellHeight)
        )
        .onChange(of: character) { _, new in
            guard new != shown else { return }
            previous = shown
            shown = new
            if reduceMotion {
                progress = 1
                onLand()
            } else {
                progress = 0
                withAnimation(.timingCurve(0.55, 0, 0.85, 0.6, duration: 0.26)) {
                    progress = 1
                } completion: {
                    onLand()
                }
            }
        }
    }
}

/// Draws the leaves for a given flip progress (0 = old char, 1 = new char).
private struct FlapMechanism: View, Animatable {
    let current: Character
    let previous: Character
    var progress: Double
    let size: CGSize

    nonisolated var animatableData: Double {
        get { progress }
        set { progress = newValue }
    }

    var body: some View {
        let h = size.height
        let falling = progress < 0.5
        ZStack {
            VStack(spacing: 0) {
                // Static top: the new character is already revealed behind the leaf.
                Leaf(character: current, size: size, half: .top)
                // Static bottom: the old character until the new leaf lands,
                // then the new one (at rest both halves show `current`).
                Leaf(character: progress < 1 ? previous : current, size: size, half: .bottom)
            }
            if progress < 1 {
                VStack(spacing: 0) {
                    if falling {
                        Leaf(character: previous, size: size, half: .top)
                            .rotation3DEffect(
                                .degrees(-180 * progress),
                                axis: (x: 1, y: 0, z: 0),
                                anchor: .bottom,
                                perspective: 0.22
                            )
                        Color.clear.frame(width: size.width, height: h / 2)
                    } else {
                        Color.clear.frame(width: size.width, height: h / 2)
                        Leaf(character: current, size: size, half: .bottom)
                            .rotation3DEffect(
                                .degrees(180 * (1 - progress)),
                                axis: (x: 1, y: 0, z: 0),
                                anchor: .top,
                                perspective: 0.22
                            )
                    }
                }
            }
            // The hinge: a hard seam across the middle.
            Rectangle()
                .fill(Theme.recess)
                .frame(width: size.width, height: max(1.5, h * 0.018))
            // Hinge pins at each side.
            HStack {
                Rectangle().fill(Theme.border).frame(width: max(2, h * 0.03), height: h * 0.09)
                Spacer()
                Rectangle().fill(Theme.border).frame(width: max(2, h * 0.03), height: h * 0.09)
            }
            .frame(width: size.width)
        }
        .frame(width: size.width, height: h)
        // Set into the board: a lit top lip and a dark well around the cell.
        .overlay(alignment: .top) {
            Rectangle().fill(Theme.Light.highlightSteel)
                .frame(height: 1)
                .padding(.horizontal, Theme.Radius.cell)
        }
        // Drawn outside the cell's frame so layout math stays exact.
        .background(
            RoundedRectangle(cornerRadius: Theme.Radius.cell + 1)
                .fill(Theme.recess)
                .padding(-max(1.5, h * 0.02))
        )
    }
}

private struct Leaf: View {
    enum Half { case top, bottom }

    let character: Character
    let size: CGSize
    let half: Half

    var body: some View {
        let h = size.height
        Text(String(character))
            .font(.dbCounter(size: h * 0.74))
            .foregroundStyle(Theme.verdigris)
            .frame(width: size.width, height: h)
            .background(
                // Top leaf catches a touch more light than the bottom.
                half == .top ? Theme.surface : Color(hex: Palette.bottleGreenDeep)
            )
            .frame(width: size.width, height: h / 2, alignment: half == .top ? .top : .bottom)
            .clipped()
            .clipShape(
                UnevenRoundedRectangle(
                    topLeadingRadius: half == .top ? Theme.Radius.cell : 0,
                    bottomLeadingRadius: half == .bottom ? Theme.Radius.cell : 0,
                    bottomTrailingRadius: half == .bottom ? Theme.Radius.cell : 0,
                    topTrailingRadius: half == .top ? Theme.Radius.cell : 0
                )
            )
    }
}

private struct SeparatorPlate: View {
    let character: Character
    let cellHeight: CGFloat

    var body: some View {
        VStack(spacing: cellHeight * 0.2) {
            if character == ":" {
                Rectangle().fill(Theme.verdigris).frame(width: cellHeight * 0.09, height: cellHeight * 0.09)
                Rectangle().fill(Theme.verdigris).frame(width: cellHeight * 0.09, height: cellHeight * 0.09)
            }
        }
        .frame(width: cellHeight * 0.28, height: cellHeight)
    }
}

/// Formats seconds as a split-flap string: "MM:SS", or "H:MM:SS" past an hour.
enum CountdownFormat {
    static func flapString(seconds: Int) -> String {
        let s = max(0, seconds)
        let h = s / 3600, m = (s % 3600) / 60, sec = s % 60
        if h > 0 { return String(format: "%d:%02d:%02d", h, m, sec) }
        return String(format: "%02d:%02d", m, sec)
    }

    static func spoken(seconds: Int) -> String {
        let s = max(0, seconds)
        let h = s / 3600, m = (s % 3600) / 60, sec = s % 60
        var parts: [String] = []
        if h > 0 { parts.append(h == 1 ? "1 hour" : "\(h) hours") }
        if m > 0 || h > 0 { parts.append(m == 1 ? "1 minute" : "\(m) minutes") }
        parts.append(sec == 1 ? "1 second" : "\(sec) seconds")
        return parts.joined(separator: ", ") + " left"
    }
}
