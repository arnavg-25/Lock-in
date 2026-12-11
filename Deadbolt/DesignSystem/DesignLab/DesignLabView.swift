import SwiftUI

enum DesignLabSection: String, CaseIterable, Identifiable {
    case flaps, vault, cards, buttons, icons, type, palette, juice
    var id: String { rawValue }

    var title: String {
        switch self {
        case .flaps: "Split-flap counter"
        case .vault: "Vault wheel"
        case .cards: "Index cards"
        case .buttons: "Plate buttons"
        case .icons: "Line icons"
        case .type: "Type"
        case .palette: "Palette"
        case .juice: "Level up and achievements"
        }
    }
}

/// Hidden component catalog. Reach it by long-pressing the Home wordmark,
/// or launch with `-designLab <section>` in Debug builds.
struct DesignLabView: View {
    var initialSection: DesignLabSection?

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: Theme.Space.xxl) {
                    Text("Every part, on the bench.")
                        .font(.dbCallout)
                        .foregroundStyle(Theme.textSecondary)

                    LabSection(.flaps) { FlapDemo() }
                    LabSection(.vault) { VaultDemo() }
                    LabSection(.cards) { CardDemo() }
                    LabSection(.buttons) { ButtonDemo() }
                    LabSection(.icons) { IconDemo() }
                    LabSection(.type) { TypeDemo() }
                    LabSection(.palette) { PaletteDemo() }
                    LabSection(.juice) {
                        ProgressLedger(delta: .sample, broken: false)
                    }
                }
                .padding(.horizontal, Theme.Space.l)
                .padding(.top, Theme.Space.m)
                .padding(.bottom, Theme.Space.xxl)
            }
            .task {
                // Wait one layout pass so the header inset is in place.
                guard let initialSection else { return }
                try? await Task.sleep(for: .milliseconds(150))
                proxy.scrollTo(initialSection, anchor: .top)
            }
        }
        .background(Theme.background.ignoresSafeArea())
        .deadboltScreen(title: "Design Lab")
    }
}

private struct LabSection<Content: View>: View {
    let section: DesignLabSection
    @ViewBuilder var content: Content

    init(_ section: DesignLabSection, @ViewBuilder content: () -> Content) {
        self.section = section
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Space.m) {
            VStack(alignment: .leading, spacing: Theme.Space.xs) {
                Text(section.title)
                    .font(.dbHeading)
                    .foregroundStyle(Theme.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                Rectangle().fill(Theme.border).frame(height: Theme.Stroke.hairline)
            }
            content
        }
        .id(section)
    }
}

// MARK: - Split-flap

private struct FlapDemo: View {
    @State private var remaining = 45 * 60
    @State private var running = true
    @State private var width: CGFloat = 320

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Space.m) {
            SplitFlapDisplay(
                text: CountdownFormat.flapString(seconds: remaining),
                cellHeight: SplitFlapDisplay.cellHeight(fitting: "00:00", width: max(0, width - 4)),
                accessibilityText: CountdownFormat.spoken(seconds: remaining)
            ) { index in
                // Minute digits landing = the once-a-minute click.
                if index <= 1 {
                    Haptics.shared.flapTick()
                    Sound.shared.play(.flapTick, volume: 0.6)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }

            Text("Bolted. See you in 45.")
                .font(.dbBody)
                .foregroundStyle(Theme.textPrimary)

            HStack(spacing: Theme.Space.m) {
                Button(running ? "Pause" : "Run") { running.toggle() }
                    .buttonStyle(.plate(.secondary))
                Button("Skip 60s") {
                    remaining = max(0, remaining - 60)
                }
                .buttonStyle(.plate(.secondary))
            }
        }
        .task(id: running) {
            guard running else { return }
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(1))
                if Task.isCancelled { break }
                remaining = remaining > 0 ? remaining - 1 : 45 * 60
            }
        }
    }
}

// MARK: - Vault

private struct VaultDemo: View {
    @State private var bolted = false
    @State private var settled = false

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Space.m) {
            VaultDoor(isBolted: bolted) { done in settled = done }
                .frame(maxWidth: 300)
                .frame(maxWidth: .infinity)

            HStack(spacing: Theme.Space.xs) {
                IconView(icon: settled ? .locked : .unlocked, size: 18,
                         color: settled ? Theme.locked : Theme.unlocked)
                Text(settled ? "Bolted" : "Open")
                    .dbLabelStyle()
                    .foregroundStyle(settled ? Theme.locked : Theme.unlocked)
            }
            .accessibilityElement(children: .combine)
            .accessibilityLabel(settled ? "Status: bolted" : "Status: open")

            Button(bolted ? "Unbolt" : "Bolt it") {
                bolted.toggle()
                if !bolted { settled = false }
            }
            .buttonStyle(.plate(bolted ? .secondary : .primary))
        }
    }
}

// MARK: - Index cards

private struct CardDemo: View {
    private let cards: [(String, String, String)] = [
        ("Biology 201", "Mitochondria", "Organelle that makes most of the cell's ATP through respiration."),
        ("Biology 201", "Osmosis", "Water moving across a membrane toward the higher solute concentration."),
        ("Biology 201", "Ribosome", "Reads mRNA and assembles amino acids into a protein."),
    ]

    var body: some View {
        ZStack {
            ForEach(Array(cards.enumerated().reversed()), id: \.offset) { i, card in
                IndexCard(header: card.0, seed: i + 11) {
                    VStack(alignment: .leading, spacing: Theme.Space.xs) {
                        Text(card.1)
                            .font(.dbTitle)
                            // Shrink long terms instead of breaking mid-word.
                            .lineLimit(2)
                            .minimumScaleFactor(0.5)
                        Text(card.2)
                            .font(.dbBody)
                            .foregroundStyle(Theme.inkSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .frame(minHeight: 200)
                .offset(x: CGFloat(i) * 6, y: CGFloat(i) * -10)
                .accessibilityHidden(i != 0)
            }
        }
        .padding(.top, Theme.Space.l)
        .padding(.trailing, Theme.Space.m)
    }
}

// MARK: - Buttons

private struct ButtonDemo: View {
    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Space.l) {
            Button("Bolt it") {}
                .buttonStyle(.plate(.primary))
            Button("Edit deck") {}
                .buttonStyle(.plate(.secondary))
            Button("Delete deck") {}
                .buttonStyle(.plate(.danger))
            VStack(alignment: .leading, spacing: Theme.Space.xs) {
                Button("Take a break") {}
                    .buttonStyle(.plate(.primary))
                    .disabled(true)
                Text("Next break in 11:42")
                    .font(.dbMonoCaption)
                    .foregroundStyle(Theme.textSecondary)
            }
        }
    }
}

// MARK: - Icons

private struct IconDemo: View {
    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 72), spacing: Theme.Space.m)],
                  alignment: .leading, spacing: Theme.Space.m) {
            ForEach(DeadboltIcon.allCases) { icon in
                VStack(spacing: Theme.Space.xs) {
                    IconView(icon: icon, size: 28)
                        .frame(width: 56, height: 56)
                        .overlay(Rectangle().strokeBorder(Theme.border, lineWidth: Theme.Stroke.hairline))
                    Text(icon.rawValue)
                        .font(.dbMonoCaption)
                        .foregroundStyle(Theme.textSecondary)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(icon.accessibilityName)
            }
        }
    }
}

// MARK: - Type

private struct TypeDemo: View {
    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Space.m) {
            Text("Keymaster").font(.dbDisplay).foregroundStyle(Theme.verdigris)
            Text("The vault is closed.").font(.dbTitle).foregroundStyle(Theme.textPrimary)
            Text("Your feed can wait.").font(.dbHeading).foregroundStyle(Theme.textPrimary)
            Text("Break earned. Spend it wisely (on flashcards). Body copy is the system face and follows Dynamic Type.")
                .font(.dbBody).foregroundStyle(Theme.textPrimary)
            Text("That's not a break, that's a getaway.")
                .font(.dbCallout).foregroundStyle(Theme.textSecondary)
            Text("Breaks available").dbLabelStyle().foregroundStyle(Theme.textSecondary)
            Text("1,240 XP · 7-day streak · 03:12:48")
                .font(.dbMono).foregroundStyle(Theme.verdigris)
        }
    }
}

// MARK: - Palette

private struct PaletteDemo: View {
    private let swatches: [(String, UInt32)] = [
        ("Vault black", Palette.vaultBlack),
        ("Bottle green", Palette.bottleGreen),
        ("Steel", Palette.steel),
        ("Steel light", Palette.steelLight),
        ("Verdigris", Palette.verdigris),
        ("Catalog paper", Palette.paper),
        ("Ink", Palette.ink),
        ("Locked red", Palette.lockedRed),
        ("Unlocked green", Palette.unlockedGreen),
    ]

    var body: some View {
        VStack(spacing: 0) {
            ForEach(swatches, id: \.1) { name, hex in
                HStack(spacing: Theme.Space.m) {
                    Rectangle()
                        .fill(Color(hex: hex))
                        .frame(width: 44, height: 44)
                        .overlay(Rectangle().strokeBorder(Theme.border, lineWidth: Theme.Stroke.hairline))
                    VStack(alignment: .leading, spacing: 2) {
                        Text(name).font(.dbBodyStrong).foregroundStyle(Theme.textPrimary)
                        Text(String(format: "#%06X", hex))
                            .font(.dbMonoCaption).foregroundStyle(Theme.textSecondary)
                    }
                    Spacer()
                    Text(String(format: "%.1f:1", Contrast.ratio(hex, Palette.vaultBlack)))
                        .font(.dbMonoCaption)
                        .foregroundStyle(Theme.textSecondary)
                        .accessibilityLabel(String(format: "Contrast on vault black %.1f to 1", Contrast.ratio(hex, Palette.vaultBlack)))
                }
                .padding(.vertical, Theme.Space.xs)
                .overlay(alignment: .bottom) {
                    Rectangle().fill(Theme.surface).frame(height: 1)
                }
            }
        }
    }
}

extension ProgressDelta {
    /// A level-up with two achievements, for the lab.
    static var sample: ProgressDelta {
        ProgressDelta(xp: 56, vaultBonus: 11, levelBefore: LevelRules.level(xp: 590),
                      levelAfter: LevelRules.level(xp: 646), totalXP: 646, gameXP: 6,
                      newAchievements: [.zeroBreakHour, .nightOwl], streak: 6)
    }
}
