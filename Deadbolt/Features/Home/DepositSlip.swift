import SwiftUI

/// The paper slip you fill in and drop: course and minutes, typed.
struct DepositSlip: View {
    @Binding var course: String
    @Binding var minutes: Int
    let courses: [String]

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Space.s) {
            HStack(alignment: .firstTextBaseline) {
                Text("Deposit slip")
                    .dbLabelStyle()
                    .foregroundStyle(Theme.inkSecondary)
                    .accessibilityAddTraits(.isHeader)
                Spacer(minLength: Theme.Space.s)
            }
            Rectangle().fill(Theme.copperDeep).frame(height: 1)

            HStack(alignment: .center) {
                Text("Course")
                    .dbLabelStyle()
                    .foregroundStyle(Theme.inkSecondary)
                Spacer(minLength: Theme.Space.s)
                Menu {
                    Picker("Course", selection: $course) {
                        ForEach(courses, id: \.self) { Text($0).tag($0) }
                    }
                } label: {
                    HStack(spacing: Theme.Space.xs) {
                        Text(course)
                            .font(.dbFillIn)
                            .foregroundStyle(Theme.ink)
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                        IconView(icon: .back, size: 14, color: Theme.ink)
                            .rotationEffect(.degrees(-90))
                    }
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
                }
                .accessibilityLabel("Course, \(course)")
            }

            HStack(spacing: Theme.Space.xs) {
                ForEach(DropLogic.presets, id: \.self) { m in
                    MinuteBox(minutes: m, isSelected: m == minutes) {
                        guard m != minutes else { return }
                        minutes = m
                        Haptics.shared.flapTick()
                        Sound.shared.play(.flapTick, volume: 0.5)
                    }
                }
            }
            .accessibilityElement(children: .contain)
            .accessibilityLabel("Minutes")

            Text(BreakRules.earnedLine(minutes: minutes))
                .font(.dbCaption)
                .foregroundStyle(Theme.inkSecondary)
                .fixedSize(horizontal: false, vertical: true)
                .contentTransition(.numericText())
                .animation(.easeOut(duration: 0.2), value: minutes)
        }
        .padding(.horizontal, Theme.Space.m)
        .padding(.top, Theme.Space.m)
        .padding(.bottom, Theme.Space.m)
        .background(
            ZStack {
                Theme.paper
                PaperGrain(seed: 147)
            }
        )
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.tight))
        .shadow(color: .black.opacity(0.35), radius: 1, y: 1)
        .shadow(color: Theme.Light.cast, radius: Theme.Light.castRadius, y: Theme.Light.castY)
    }
}

/// One printed box on the slip. Selected = inked in.
private struct MinuteBox: View {
    let minutes: Int
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text("\(minutes)")
                .font(.dbMonoStrong)
                .foregroundStyle(isSelected ? Theme.paper : Theme.ink)
                .frame(maxWidth: .infinity, minHeight: 44)
                .background(isSelected ? Theme.ink : Color.clear)
                .overlay(
                    Rectangle()
                        .strokeBorder(Theme.ink.opacity(isSelected ? 0 : 0.28), lineWidth: 1)
                )
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .animation(.easeOut(duration: 0.12), value: isSelected)
        .accessibilityLabel("\(minutes) minutes")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
