import SwiftUI

/// A machined plate: cast verdigris (primary), milled steel (secondary) or
/// enamelled red (danger). Depth comes from light: a lit top edge and the
/// plate's own thickness along the bottom. Pressing sinks the plate onto
/// its thickness, like a key going down.
struct PlateButtonStyle: ButtonStyle {
    enum Kind {
        /// Verdigris plate, ink lettering. One per screen, bottom third.
        case primary
        /// Steel plate, paper lettering.
        case secondary
        /// Red enamel. For destructive, never for "end session" (there is none).
        case danger
    }

    var kind: Kind = .primary
    var fullWidth: Bool = true

    func makeBody(configuration: Configuration) -> some View {
        PlateButtonBody(configuration: configuration, kind: kind, fullWidth: fullWidth)
    }
}

private struct PlateButtonBody: View {
    let configuration: ButtonStyle.Configuration
    let kind: PlateButtonStyle.Kind
    let fullWidth: Bool

    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var face: Color {
        guard isEnabled else { return Theme.recess }
        switch kind {
        case .primary: return Theme.verdigris
        case .secondary: return Theme.surface
        case .danger: return Theme.locked
        }
    }

    private var depth: Color {
        switch kind {
        case .primary: return Theme.verdigrisDeep
        case .secondary: return Theme.recess
        case .danger: return Theme.lockedDeep
        }
    }

    private var label: Color {
        guard isEnabled else { return Theme.textSecondary }
        switch kind {
        case .primary, .danger: return Theme.onAccent
        case .secondary: return Theme.textPrimary
        }
    }

    private var highlight: Color {
        kind == .secondary ? Theme.Light.highlightSteel : Theme.Light.highlight
    }

    var body: some View {
        let pressed = configuration.isPressed && isEnabled
        let t = Theme.Light.thickness
        let shape = RoundedRectangle(cornerRadius: Theme.Radius.plate, style: .continuous)
        configuration.label
            .font(.dbButton)
            .dynamicTypeSize(...DynamicTypeSize.accessibility1)
            .foregroundStyle(label)
            .multilineTextAlignment(.center)
            .minimumScaleFactor(0.75)
            .padding(.horizontal, Theme.Space.l)
            .padding(.vertical, Theme.Space.m)
            .frame(maxWidth: fullWidth ? .infinity : nil, minHeight: 56)
            .background(
                shape.fill(face)
                    .brightness(pressed ? -0.06 : 0)
                    .overlay(alignment: .top) {
                        // Lit top edge; it goes dark when the plate is down.
                        Rectangle()
                            .fill(pressed || !isEnabled ? .clear : highlight)
                            .frame(height: 1)
                            .padding(.horizontal, Theme.Radius.plate)
                    }
            )
            .offset(y: pressed ? t : 0)
            .background(
                // Plate thickness: only visible while the plate is up.
                shape.fill(isEnabled ? depth : .clear).offset(y: t)
            )
            .padding(.bottom, t)
            .contentShape(Rectangle())
            .animation(reduceMotion ? nil : .spring(duration: 0.12, bounce: 0), value: pressed)
            .onChange(of: configuration.isPressed) { _, down in
                if down && isEnabled { Haptics.shared.press() }
            }
    }
}

extension ButtonStyle where Self == PlateButtonStyle {
    static var plate: PlateButtonStyle { PlateButtonStyle() }
    static func plate(_ kind: PlateButtonStyle.Kind, fullWidth: Bool = true) -> PlateButtonStyle {
        PlateButtonStyle(kind: kind, fullWidth: fullWidth)
    }
}
