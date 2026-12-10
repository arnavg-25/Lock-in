import SwiftUI

/// The cast-bronze night-depository plate. Its dark mouth is the drop target.
/// Holding the plate for 1.2 s drops the slip too (hold-to-confirm, with
/// escalating haptics, so a stray tap never starts a session). VoiceOver
/// activates it directly.
struct NightDepositoryChute: View {
    /// 0...1 while a slip is dragged toward it: the mouth's lip warms up.
    var readiness: Double
    /// Bumps when a slip lands, to thud the plate.
    var thud: Int
    var accessibilityText: String
    var onMouthFrame: (CGRect) -> Void
    var action: () -> Void

    static let holdDuration: Double = 1.2
    private static let holdSteps = 12

    @State private var holding = false
    @State private var hold: Double = 0
    @State private var holdTask: Task<Void, Never>?

    var body: some View {
        ChutePlate(readiness: max(readiness, hold), hold: hold, thud: thud, onMouthFrame: onMouthFrame)
            .environment(\.chutePressed, holding)
            .contentShape(Rectangle())
            .onLongPressGesture(minimumDuration: Self.holdDuration, maximumDistance: 30) {
                holdTask?.cancel()
                holding = false
                hold = 0
                action()
            } onPressingChanged: { pressing in
                if pressing { startHold() } else { cancelHold() }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityAddTraits(.isButton)
            .accessibilityLabel(accessibilityText)
            .accessibilityHint("Bolts the session. There is no way out early.")
            .accessibilityAction(.default) { action() }
    }

    private func startHold() {
        holding = true
        Haptics.shared.press()
        holdTask?.cancel()
        holdTask = Task { @MainActor in
            for i in 1...Self.holdSteps {
                try? await Task.sleep(for: .seconds(Self.holdDuration / Double(Self.holdSteps)))
                guard !Task.isCancelled else { return }
                let p = Double(i) / Double(Self.holdSteps)
                withAnimation(.linear(duration: Self.holdDuration / Double(Self.holdSteps))) { hold = p }
                Haptics.shared.holdStep(progress: p)
            }
        }
    }

    private func cancelHold() {
        holdTask?.cancel()
        holding = false
        withAnimation(.easeOut(duration: 0.2)) { hold = 0 }
    }
}

private extension EnvironmentValues {
    @Entry var chutePressed = false
}

private struct ChutePlate: View {
    var readiness: Double
    var hold: Double
    var thud: Int
    var onMouthFrame: (CGRect) -> Void

    @Environment(\.chutePressed) private var pressed
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var thudScale: CGFloat = 1

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: Theme.Radius.plate, style: .continuous)
        let t = Theme.Light.thickness
        VStack(spacing: Theme.Space.m) {
            Text("Night Depository")
                .font(.dbHeading)
                .textCase(.uppercase)
                .tracking(2)
                .foregroundStyle(Theme.onAccent)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .accessibilityHidden(true)

            Mouth(readiness: readiness, hold: hold)
                .frame(height: 46)
                .onGeometryChange(for: CGRect.self) { $0.frame(in: .named(HomeView.space)) } action: { frame in
                    // Only the plate at rest defines the target; the press
                    // and thud wobble would make the frame oscillate.
                    if !pressed && thudScale == 1 { onMouthFrame(frame) }
                }

            Text("Drag the slip in, or hold to drop")
                .font(.dbCallout)
                .foregroundStyle(Theme.onAccent)
                .multilineTextAlignment(.center)
                .accessibilityHidden(true)
        }
        .padding(.horizontal, Theme.Space.l)
        .padding(.top, Theme.Space.l)
        .padding(.bottom, Theme.Space.m)
        .frame(maxWidth: 320)
        .background(
            shape.fill(Theme.verdigris)
                .brightness(pressed ? -0.05 : 0)
                .overlay(alignment: .top) {
                    Rectangle().fill(pressed ? .clear : Theme.Light.highlight)
                        .frame(height: 1)
                        .padding(.horizontal, Theme.Radius.plate)
                }
                .overlay { Screws() }
        )
        .offset(y: pressed ? t : 0)
        .background(shape.fill(Theme.verdigrisDeep).offset(y: t))
        .padding(.bottom, t)
        .scaleEffect(thudScale)
        .animation(.spring(duration: 0.12, bounce: 0), value: pressed)
        .onChange(of: thud) {
            guard !reduceMotion else { return }
            thudScale = 0.985
            withAnimation(.spring(duration: 0.35, bounce: 0.2)) { thudScale = 1 }
        }
    }
}

/// The slot: a dark well with a steel lip that warms toward paper as a slip
/// approaches. While the plate is held, a paper edge slides along the lip.
private struct Mouth: View {
    var readiness: Double
    var hold: Double

    var body: some View {
        RoundedRectangle(cornerRadius: 4, style: .continuous)
            .fill(Color(hex: Palette.pit))
            .overlay(alignment: .top) {
                // The well's shadowed upper wall.
                Rectangle().fill(Color.black).frame(height: 8)
                    .clipShape(UnevenRoundedRectangle(topLeadingRadius: 4, topTrailingRadius: 4))
            }
            .overlay(alignment: .bottom) {
                // The lip the slip slides over.
                Rectangle()
                    .fill(readiness > 0 ? Theme.paper.opacity(0.25 + 0.55 * readiness) : Theme.border.opacity(0.6))
                    .frame(height: 2)
                    .padding(.horizontal, 6)
            }
            .overlay(alignment: .bottomLeading) {
                GeometryReader { g in
                    let w = max(0, g.size.width - 12)
                    Rectangle()
                        .fill(Theme.paper)
                        .frame(width: w * hold, height: 3)
                        .position(x: 6 + w * hold / 2, y: g.size.height - 1.5)
                }
            }
            .animation(.easeOut(duration: 0.15), value: readiness)
    }
}

private struct Screws: View {
    var body: some View {
        GeometryReader { geo in
            let inset: CGFloat = 12
            ForEach(0..<4, id: \.self) { i in
                Screw()
                    .position(
                        x: i % 2 == 0 ? inset : geo.size.width - inset,
                        y: i < 2 ? inset : geo.size.height - inset
                    )
            }
        }
        .accessibilityHidden(true)
    }
}

private struct Screw: View {
    var body: some View {
        Circle()
            .fill(Theme.verdigrisDeep)
            .frame(width: 9, height: 9)
            .overlay(
                Rectangle().fill(Theme.ink.opacity(0.55)).frame(width: 7, height: 1.2)
                    .rotationEffect(.degrees(35))
            )
            .overlay(alignment: .top) {
                Circle().trim(from: 0.55, to: 0.95).stroke(Theme.Light.highlight, lineWidth: 0.8)
            }
    }
}
