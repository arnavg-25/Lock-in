import SwiftUI

/// "Lock in": the slip is in, the door is open, and the session starts the
/// moment Guided Access does. First time through, the setup steps are open.
struct LockInPanel: View {
    let plan: SessionPlan
    let onCancel: () -> Void

    @AppStorage("guidedAccess.setupSeen") private var setupSeen = false
    @State private var showSetup = false

    var body: some View {
        // A plain scroll view: the setup steps outgrow small phones.
        ScrollView { content }
            .scrollBounceBehavior(.basedOnSize)
            .scrollIndicators(.hidden)
            .safeAreaInset(edge: .bottom, spacing: Theme.Space.s) {
                Button("Take the slip back", action: onCancel)
                    .font(.dbBodyStrong)
                    .foregroundStyle(Theme.verdigris)
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .background(Theme.background)
                    .accessibilityHint("Nothing has started yet.")
            }
            .onAppear { showSetup = !setupSeen }
    }

    private var content: some View {
        VStack(spacing: Theme.Space.m) {
            Text("Lock in")
                .font(.dbTitle)
                .foregroundStyle(Theme.textPrimary)
                .accessibilityAddTraits(.isHeader)

            Text("Triple-click the side button, then tap Start.")
                .font(.dbFillIn)
                .foregroundStyle(Theme.verdigris)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)

            Text("The \(plan.minutes)-minute timer starts the moment Guided Access does. Notifications wait until you're out.")
                .font(.dbCallout)
                .foregroundStyle(Theme.textSecondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)

            setupCard
                .padding(.top, Theme.Space.xs)
                .padding(.bottom, Theme.Space.m)
        }
    }

    private var setupCard: some View {
        VStack(alignment: .leading, spacing: 0) {
            Button {
                withAnimation(.easeOut(duration: 0.25)) { showSetup.toggle() }
                setupSeen = true
            } label: {
                HStack {
                    Text(showSetup ? "Guided Access setup" : "First time? Set up Guided Access")
                        .font(.dbBodyStrong)
                        .foregroundStyle(Theme.ink)
                    Spacer()
                    IconView(icon: .back, size: 14, color: Theme.ink)
                        .rotationEffect(.degrees(showSetup ? 90 : -90))
                }
                .frame(minHeight: 44)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityAddTraits(showSetup ? .isSelected : [])

            if showSetup {
                Rectangle().fill(Theme.cardHeaderRule).frame(height: 1)
                VStack(alignment: .leading, spacing: Theme.Space.s) {
                    step(1, "Settings › Accessibility › Guided Access: turn it on.")
                    step(2, "Passcode Settings › Set Guided Access Passcode. Pick one you won't type on reflex, or have a friend set it.")
                    step(3, "In the same screen, turn Face ID off. A glance shouldn't let you out.")
                    step(4, "Come back here and triple-click. Optional: Options › Time Limit → \(plan.minutes) min, so it lets you out on its own.")
                }
                .padding(.vertical, Theme.Space.s)
                .transition(.opacity)
            }
        }
        .padding(.horizontal, Theme.Space.m)
        .background(ZStack { Theme.paper; PaperGrain(seed: 311) })
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.tight))
        .shadow(color: .black.opacity(0.35), radius: 1, y: 1)
        .shadow(color: Theme.Light.cast, radius: Theme.Light.castRadius, y: Theme.Light.castY)
    }

    private func step(_ n: Int, _ text: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: Theme.Space.s) {
            Text("\(n)")
                .font(.dbMonoStrong)
                .foregroundStyle(Theme.verdigrisDeep)
            Text(text)
                .font(.dbCallout)
                .foregroundStyle(Theme.ink)
                .fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .combine)
    }
}
