import SwiftUI

/// The paper slip you fill in and drop: course, minutes, break interval.
struct DepositSlip: View {
    let courses: [Course]
    var course: Course?
    var onPickCourse: (Course) -> Void
    var onNewCourse: () -> Void
    @Binding var minutes: Int
    @Binding var breakEvery: Int
    var onCustomLength: () -> Void

    private var isCustom: Bool { !DropLogic.presets.contains(minutes) }

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Space.s) {
            Text("Deposit slip")
                .dbLabelStyle()
                .foregroundStyle(Theme.inkSecondary)
                .accessibilityAddTraits(.isHeader)
            Rectangle().fill(Theme.verdigrisDeep).frame(height: 1)

            courseRow

            HStack(spacing: Theme.Space.xs) {
                ForEach(DropLogic.presets, id: \.self) { m in
                    MinuteBox(text: "\(m)", label: "\(m) minutes", isSelected: m == minutes) {
                        guard m != minutes else { return }
                        minutes = m
                        tick()
                    }
                }
                MinuteBox(text: isCustom ? "\(minutes)" : "···",
                          label: isCustom ? "\(minutes) minutes, custom" : "Other length",
                          isSelected: isCustom,
                          action: onCustomLength)
            }
            .accessibilityElement(children: .contain)
            .accessibilityLabel("Minutes")

            Menu {
                Picker("One break per", selection: $breakEvery) {
                    ForEach(BreakRules.everyOptions, id: \.self) { Text("Every \($0) min").tag($0) }
                }
            } label: {
                HStack(alignment: .firstTextBaseline, spacing: Theme.Space.xxs) {
                    Text(BreakRules.earnedLine(minutes: minutes, every: breakEvery))
                        .font(.dbCaption)
                        .foregroundStyle(Theme.inkSecondary)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                    IconView(icon: .back, size: 10, color: Theme.inkSecondary)
                        .rotationEffect(.degrees(-90))
                }
                .frame(minHeight: 32, alignment: .leading)
                .contentShape(Rectangle())
            }
            .accessibilityLabel(BreakRules.earnedLine(minutes: minutes, every: breakEvery))
            .accessibilityHint("Change how often a break is earned.")
            .animation(.easeOut(duration: 0.2), value: minutes)
        }
        .padding(Theme.Space.m)
        .background(ZStack { Theme.paper; PaperGrain(seed: 147) })
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.tight))
        .shadow(color: .black.opacity(0.35), radius: 1, y: 1)
        .shadow(color: Theme.Light.cast, radius: Theme.Light.castRadius, y: Theme.Light.castY)
    }

    @ViewBuilder
    private var courseRow: some View {
        HStack(alignment: .center) {
            Text("Course")
                .dbLabelStyle()
                .foregroundStyle(Theme.inkSecondary)
            Spacer(minLength: Theme.Space.s)
            if courses.isEmpty {
                Button(action: onNewCourse) { courseLabel("Name a course", placeholder: true) }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Course: none yet. Name a course.")
            } else {
                Menu {
                    ForEach(courses) { c in
                        Button {
                            onPickCourse(c)
                        } label: {
                            if c.id == course?.id { Label(c.name, systemImage: "checkmark") } else { Text(c.name) }
                        }
                    }
                    Divider()
                    Button("New course…", action: onNewCourse)
                } label: {
                    courseLabel(course?.name ?? "Pick a course", placeholder: course == nil)
                }
                .accessibilityLabel("Course, \(course?.name ?? "none")")
            }
        }
    }

    private func courseLabel(_ text: String, placeholder: Bool) -> some View {
        HStack(spacing: Theme.Space.xs) {
            Text(text)
                .font(.dbFillIn)
                .foregroundStyle(placeholder ? Theme.inkSecondary : Theme.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            IconView(icon: .back, size: 14, color: Theme.ink)
                .rotationEffect(.degrees(-90))
        }
        .frame(minHeight: 44)
        .contentShape(Rectangle())
    }

    private func tick() {
        Haptics.shared.flapTick()
        Sound.shared.play(.flapTick, volume: 0.5)
    }
}

/// One printed box on the slip. Selected = inked in.
private struct MinuteBox: View {
    let text: String
    let label: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(text)
                .font(.dbMonoStrong)
                .foregroundStyle(isSelected ? Theme.paper : Theme.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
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
        .accessibilityLabel(label)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
