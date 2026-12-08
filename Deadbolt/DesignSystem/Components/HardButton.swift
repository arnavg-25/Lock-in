import SwiftUI

/// A machined, slab-like button: hard 2-pt border, zero-blur offset shadow.
/// Pressing drives the slab into its shadow, like a real key going down.
struct HardButtonStyle: ButtonStyle {
    enum Kind {
        /// Brass plate, ink lettering. One per screen, bottom third.
        case primary
        /// Gunmetal slab, paper lettering.
        case secondary
        /// Locked-red slab. For destructive, never for "end session" (there is none).
        case danger
    }

    var kind: Kind = .primary
    var fullWidth: Bool = true

    func makeBody(configuration: Configuration) -> some View {
        HardButtonBody(configuration: configuration, kind: kind, fullWidth: fullWidth)
    }
}

private struct HardButtonBody: View {
    let configuration: ButtonStyle.Configuration
    let kind: HardButtonStyle.Kind
    let fullWidth: Bool

    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var fill: Color {
        guard isEnabled else { return Theme.recess }
        switch kind {
        case .primary: return configuration.isPressed ? Theme.brassDeep : Theme.brass
        case .secondary: return Theme.surface
        case .danger: return Theme.locked
        }
    }

    private var label: Color {
        guard isEnabled else { return Theme.textSecondary }
        switch kind {
        case .primary, .danger: return Theme.ink
        case .secondary: return Theme.textPrimary
        }
    }

    private var edge: Color {
        guard isEnabled else { return Theme.border }
        switch kind {
        case .primary: return Theme.brassDeep
        case .secondary: return Theme.borderStrong
        case .danger: return Theme.ink
        }
    }

    /// The slab's visible side. On a near-black screen a black shadow vanishes,
    /// so the offset block is a deeper tone of the slab itself: plate thickness.
    private var side: Color {
        switch kind {
        case .primary: return Theme.brassDeep
        case .secondary: return Theme.border
        case .danger: return Theme.lockedDeep
        }
    }

    var body: some View {
        let pressed = configuration.isPressed && isEnabled
        let offset = Theme.Shadow.offset
        configuration.label
            .font(.dbButton)
            .foregroundStyle(label)
            .multilineTextAlignment(.center)
            .padding(.horizontal, Theme.Space.l)
            .padding(.vertical, Theme.Space.m)
            .frame(maxWidth: fullWidth ? .infinity : nil, minHeight: 56)
            .background(fill)
            .overlay(
                Rectangle().strokeBorder(edge, lineWidth: Theme.Stroke.regular)
            )
            // Disabled slabs sit flush: no shadow, no lift.
            .offset(x: pressed ? offset.width : 0, y: pressed ? offset.height : 0)
            .background(
                Rectangle()
                    .fill(isEnabled ? side : .clear)
                    .offset(offset)
            )
            .contentShape(Rectangle())
            .animation(reduceMotion ? nil : .easeOut(duration: 0.08), value: pressed)
            .onChange(of: configuration.isPressed) { _, down in
                if down && isEnabled { Haptics.shared.press() }
            }
    }
}

extension ButtonStyle where Self == HardButtonStyle {
    static var hard: HardButtonStyle { HardButtonStyle() }
    static func hard(_ kind: HardButtonStyle.Kind, fullWidth: Bool = true) -> HardButtonStyle {
        HardButtonStyle(kind: kind, fullWidth: fullWidth)
    }
}
