import SwiftUI

/// What was dropped into the chute. Phase 2 replaces this with the persisted
/// SwiftData session (start/end timestamps are already the source of truth).
struct PreviewSession: Equatable {
    let course: String
    let minutes: Int
    let start: Date

    var endsAt: Date { start.addingTimeInterval(TimeInterval(minutes * 60)) }
}

/// Below Home: the vault. The door bolts, steps back, and the split-flap
/// countdown takes the screen.
///
/// Phase 1 preview: there is no lock yet, so it offers "End preview".
/// The real session screen (Phase 2) has no way out early.
struct VaultPreviewView: View {
    let session: PreviewSession
    var onEnd: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var bolted = false
    @State private var settled = false
    @State private var showTime = false
    @State private var width: CGFloat = 0

    var body: some View {
        VStack(spacing: 0) {
            Spacer(minLength: Theme.Space.l)

            VaultDoor(isBolted: bolted) { isBolted in
                if isBolted {
                    withAnimation(reduceMotion ? .easeOut(duration: 0.2) : .spring(duration: 0.7, bounce: 0)) {
                        settled = true
                    } completion: {
                        showTime = true
                    }
                } else {
                    onEnd()
                }
            }
            .frame(width: settled ? 128 : 300, height: settled ? 128 : 300)
            .accessibilityElement()
            .accessibilityLabel(bolted ? "Vault bolted" : "Vault open")

            if settled {
                VStack(spacing: Theme.Space.m) {
                    Text(session.course)
                        .font(.dbFillIn)
                        .foregroundStyle(Theme.textPrimary)
                    TimelineView(.periodic(from: session.start, by: 1)) { context in
                        let left = Int(session.endsAt.timeIntervalSince(context.date).rounded(.up))
                        let real = CountdownFormat.flapString(seconds: left)
                        // Flaps arrive blank and cascade to the time.
                        let text = showTime ? real : String(real.map { $0.isNumber ? "0" : $0 })
                        SplitFlapDisplay(
                            text: text,
                            cellHeight: SplitFlapDisplay.cellHeight(fitting: real, width: max(1, width), maxHeight: 118),
                            accessibilityText: CountdownFormat.spoken(seconds: left)
                        ) { index in
                            // A soft tick when a minute digit turns.
                            if index == real.count - 4 { Haptics.shared.flapTick() }
                        }
                    }
                    Text("Bolted. See you in \(session.minutes).")
                        .font(.dbBody)
                        .foregroundStyle(Theme.textSecondary)
                }
                .padding(.top, Theme.Space.xl)
                .transition(.opacity.combined(with: .offset(y: reduceMotion ? 0 : 20)))
            }

            Spacer(minLength: Theme.Space.l)

            VStack(spacing: Theme.Space.xxs) {
                Button("End preview", action: endTapped)
                    .font(.dbBodyStrong)
                    .foregroundStyle(Theme.copper)
                    .frame(minHeight: 44)
                Text("Phase 1 preview. The real lock arrives in Phase 2.")
                    .font(.dbCaption)
                    .foregroundStyle(Theme.textSecondary)
                    .multilineTextAlignment(.center)
            }
            .opacity(settled ? 1 : 0)
            .disabled(!settled)
        }
        .padding(.horizontal, Theme.Space.l)
        .padding(.bottom, Theme.Space.m)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .onGeometryChange(for: CGFloat.self) { $0.size.width - 2 * Theme.Space.l } action: { width = $0 }
        .background(Theme.background)
        .task {
            // Let the descent land before the bolts throw.
            try? await Task.sleep(for: .milliseconds(reduceMotion ? 300 : 900))
            bolted = true
        }
    }

    private func endTapped() {
        withAnimation(.easeInOut(duration: 0.3)) {
            settled = false
            showTime = false
        }
        bolted = false // unbolts with its sound; the door's settle calls onEnd
    }
}
