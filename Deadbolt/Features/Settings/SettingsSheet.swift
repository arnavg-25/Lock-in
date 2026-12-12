import SwiftUI

/// Appearance, and how to get out of Guided Access.
struct SettingsSheet: View {
    @AppStorage(AppearanceChoice.storageKey) private var appearance = AppearanceChoice.system.rawValue
    @AppStorage(Sound.mutedKey) private var muted = false
    @AppStorage(Onboarding.doneKey) private var onboarded = true
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.Space.xl) {
                Text("Settings")
                    .font(.dbTitle)
                    .foregroundStyle(Theme.textPrimary)
                    .accessibilityAddTraits(.isHeader)

                VStack(alignment: .leading, spacing: Theme.Space.s) {
                    Text("Appearance")
                        .font(.dbHeading)
                        .foregroundStyle(Theme.textPrimary)
                        .accessibilityAddTraits(.isHeader)
                    Picker("Appearance", selection: $appearance) {
                        ForEach(AppearanceChoice.allCases) { Text($0.title).tag($0.rawValue) }
                    }
                    .pickerStyle(.segmented)
                    Text("Match iPhone follows your Light/Dark setting in Control Center.")
                        .font(.dbCallout)
                        .foregroundStyle(Theme.textSecondary)
                }

                Toggle(isOn: Binding(
                    get: { !muted },
                    set: { on in
                        muted = !on
                        if on { Sound.shared.play(.boltClunk) }
                    }
                )) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Sound effects")
                            .font(.dbBodyStrong)
                            .foregroundStyle(Theme.textPrimary)
                        Text("The bolt latch and slip ticks. Haptics stay on either way, and the silent switch mutes them too.")
                            .font(.dbCallout)
                            .foregroundStyle(Theme.textSecondary)
                    }
                }
                .tint(Theme.verdigris)

                VStack(alignment: .leading, spacing: Theme.Space.s) {
                    Text("Leaving Guided Access")
                        .font(.dbHeading)
                        .foregroundStyle(Theme.textPrimary)
                        .accessibilityAddTraits(.isHeader)
                    Text("iOS only lets you end Guided Access yourself. No app can switch it off, including Deadbolt, so when the vault opens:")
                        .font(.dbBody)
                        .foregroundStyle(Theme.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                    step(1, "Triple-click the side button.")
                    step(2, "Enter your Guided Access passcode.")
                    step(3, "Tap End, top left.")
                    Button("Run the first-time setup again") {
                        dismiss()
                        onboarded = false
                    }
                    .font(.dbBodyStrong)
                    .foregroundStyle(Theme.verdigris)
                    .frame(minHeight: 44)
                    Text("Forgot the passcode? Force-restart the iPhone (volume up, volume down, then hold the side button). Guided Access ends, and an unfinished session counts as broken.")
                        .font(.dbCallout)
                        .foregroundStyle(Theme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(Theme.Space.l)
        }
        .background(Theme.background.ignoresSafeArea())
        .safeAreaInset(edge: .bottom, spacing: 0) {
            Button("Done") { dismiss() }
                .buttonStyle(.plate)
                .padding(.horizontal, Theme.Space.l)
                .padding(.bottom, Theme.Space.s)
                .background(Theme.background)
        }
        .presentationDetents([.large])
    }

    private func step(_ n: Int, _ text: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: Theme.Space.s) {
            Text("\(n)")
                .font(.dbMonoStrong)
                .foregroundStyle(Theme.verdigris)
            Text(text)
                .font(.dbBody)
                .foregroundStyle(Theme.textPrimary)
        }
        .accessibilityElement(children: .combine)
    }
}
