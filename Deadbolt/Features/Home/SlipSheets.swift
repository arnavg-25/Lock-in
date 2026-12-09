import SwiftData
import SwiftUI

/// Name a new course: a blank index card you write on.
struct NewCourseSheet: View {
    let existing: [Course]
    var onAdd: (Course) -> Void

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @FocusState private var focused: Bool

    private var cleaned: String? { Course.cleanName(name) }
    private var duplicate: Bool {
        guard let c = cleaned else { return false }
        return existing.contains { $0.name.caseInsensitiveCompare(c) == .orderedSame }
    }

    var body: some View {
        VStack(spacing: Theme.Space.l) {
            IndexCard(header: "New course", seed: 7) {
                TextField("Course name", text: $name, prompt: Text("e.g. Organic Chemistry").foregroundStyle(Theme.inkSecondary))
                    .font(.dbFillIn)
                    .foregroundStyle(Theme.ink)
                    .tint(Theme.verdigrisDeep)
                    .focused($focused)
                    .submitLabel(.done)
                    .onSubmit(add)
                    .onChange(of: name) { _, v in
                        if v.count > Course.maxNameLength { name = String(v.prefix(Course.maxNameLength)) }
                    }
                    .padding(.vertical, Theme.Space.xs)
                    .accessibilityLabel("Course name")
            }
            if duplicate {
                Text("That course is already in the drawer.")
                    .font(.dbCaption)
                    .foregroundStyle(Theme.textSecondary)
            }
            Button("File it", action: add)
                .buttonStyle(.plate)
                .disabled(cleaned == nil || duplicate)
        }
        .padding(Theme.Space.l)
        .frame(maxHeight: .infinity, alignment: .top)
        .background(Theme.background.ignoresSafeArea())
        .presentationDetents([.medium])
        .presentationBackground(Theme.background)
        .onAppear { focused = true }
    }

    private func add() {
        guard let n = cleaned, !duplicate else { return }
        let course = Course(name: n)
        context.insert(course)
        try? context.save()
        Haptics.shared.press()
        onAdd(course)
        dismiss()
    }
}

/// Any length from 15 minutes to 4 hours, in steps of 5.
struct LengthSheet: View {
    @Binding var minutes: Int
    @Environment(\.dismiss) private var dismiss
    @State private var value = 45

    private var options: [Int] {
        #if DEBUG
        SessionClock.lengthOptions(debug: true)
        #else
        SessionClock.lengthOptions(debug: false)
        #endif
    }

    var body: some View {
        VStack(spacing: Theme.Space.l) {
            Text("Session length")
                .font(.dbHeading)
                .foregroundStyle(Theme.textPrimary)
                .accessibilityAddTraits(.isHeader)

            HStack(spacing: Theme.Space.m) {
                Button("Shorter") { step(-1) }
                    .buttonStyle(.plate(.secondary, fullWidth: false))
                    .disabled(value == options.first)
                VStack(spacing: Theme.Space.xxs) {
                    Text("\(value)")
                        .font(.dbCounter(size: 56))
                        .foregroundStyle(Theme.verdigris)
                        .contentTransition(.numericText())
                        .monospacedDigit()
                    Text("minutes").dbLabelStyle().foregroundStyle(Theme.textSecondary)
                }
                .frame(minWidth: 110)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(value) minutes")
                .accessibilityAdjustableAction { dir in
                    step(dir == .increment ? 1 : -1)
                }
                Button("Longer") { step(1) }
                    .buttonStyle(.plate(.secondary, fullWidth: false))
                    .disabled(value == options.last)
            }

            if value < SessionClock.minMinutes {
                Text("Debug builds only. Release starts at \(SessionClock.minMinutes).")
                    .font(.dbCaption)
                    .foregroundStyle(Theme.textSecondary)
            }

            Button("Use \(value) minutes") {
                minutes = value
                dismiss()
            }
            .buttonStyle(.plate)
        }
        .padding(Theme.Space.l)
        .frame(maxHeight: .infinity, alignment: .top)
        .background(Theme.background.ignoresSafeArea())
        .presentationDetents([.medium])
        .presentationBackground(Theme.background)
        .onAppear { value = options.contains(minutes) ? minutes : 45 }
    }

    private func step(_ d: Int) {
        guard let i = options.firstIndex(of: value) else { return }
        let j = min(max(0, i + d), options.count - 1)
        withAnimation(.easeOut(duration: 0.15)) { value = options[j] }
        Haptics.shared.flapTick()
    }
}
