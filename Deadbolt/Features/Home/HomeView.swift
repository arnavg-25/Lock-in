import SwiftUI

/// Phase 1 placeholder home. Sessions, courses and stats arrive in Phase 2+.
/// Long-press the wordmark to open the hidden Design Lab.
struct HomeView: View {
    @Environment(AppRouter.self) private var router

    var body: some View {
        // At large accessibility text sizes the page no longer fits: scroll
        // instead of truncating.
        ViewThatFits(in: .vertical) {
            content
            ScrollView { content }
                .scrollBounceBehavior(.basedOnSize)
        }
        .background(Theme.background.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
    }

    private var content: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Deadbolt")
                .font(.dbDisplay)
                .foregroundStyle(Theme.brass)
                .padding(.top, Theme.Space.xl)
                .accessibilityAddTraits(.isHeader)
                .onLongPressGesture(minimumDuration: 0.8) {
                    Haptics.shared.press()
                    router.path.append(.designLab(section: nil))
                }
                .accessibilityAction(named: "Open Design Lab") {
                    router.path.append(.designLab(section: nil))
                }

            Text("The vault is still being built.")
                .font(.dbBody)
                .foregroundStyle(Theme.textSecondary)
                .padding(.top, Theme.Space.xs)

            Spacer(minLength: Theme.Space.l)

            VaultWheel(progress: 0)
                .frame(maxWidth: 280)
                .frame(maxWidth: .infinity)

            Spacer(minLength: Theme.Space.l)

            HStack(spacing: Theme.Space.xs) {
                IconView(icon: .unlocked, size: 18, color: Theme.unlocked)
                Text("Open")
                    .dbLabelStyle()
                    .foregroundStyle(Theme.unlocked)
            }
            .accessibilityElement(children: .combine)
            .accessibilityLabel("Status: open")

            Text("Sessions arrive in Phase 2. Hold the wordmark for the Design Lab.")
                .font(.dbCallout)
                .foregroundStyle(Theme.textSecondary)
                .padding(.top, Theme.Space.xs)
                .padding(.bottom, Theme.Space.l)
        }
        .padding(.horizontal, Theme.Space.l)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}
