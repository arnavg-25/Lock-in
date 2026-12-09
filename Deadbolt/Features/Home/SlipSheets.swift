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

/// Session length three ways: step it by 15 minutes, type an exact
/// number, or say when you want out ("until 4:30 PM").
struct LengthSheet: View {
    @Binding var minutes: Int
    @Environment(\.dismiss) private var dismiss
    @State private var value = 45
    @State private var exactText = ""
    @State private var until = Date.now.addingTimeInterval(3600)
    @State private var source: Source = .step
    /// The picker's starting time is set on open; that isn't a choice.
    @State private var settingUp = true
    @FocusState private var typing: Bool

    private enum Source { case step, exact, until }

    private var debug: Bool {
        #if DEBUG
        true
        #else
        false
        #endif
    }

    private var issue: SessionClock.LengthIssue? { SessionClock.issue(for: value, debug: debug) }

    var body: some View {
        VStack(spacing: Theme.Space.l) {
            Text("Session length")
                .font(.dbHeading)
                .foregroundStyle(Theme.textPrimary)
                .accessibilityAddTraits(.isHeader)

            HStack(spacing: Theme.Space.m) {
                Button { step(up: false) } label: {
                    Text("−15").font(.dbMonoStrong).frame(minWidth: 40)
                }
                .buttonStyle(.plate(.secondary, fullWidth: false))
                .disabled(value <= SessionClock.minLength(debug: debug))
                .accessibilityLabel("Shorter, 15 minutes")
                VStack(spacing: Theme.Space.xxs) {
                    Text("\(value)")
                        .font(.dbCounter(size: 56))
                        .foregroundStyle(issue == nil ? Theme.verdigris : Theme.locked)
                        .contentTransition(.numericText())
                        .monospacedDigit()
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                    Text("minutes").dbLabelStyle().foregroundStyle(Theme.textSecondary)
                }
                .frame(maxWidth: .infinity)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(value) minutes")
                .accessibilityAdjustableAction { step(up: $0 == .increment) }
                Button { step(up: true) } label: {
                    Text("+15").font(.dbMonoStrong).frame(minWidth: 40)
                }
                .buttonStyle(.plate(.secondary, fullWidth: false))
                .disabled(value >= SessionClock.maxMinutes)
                .accessibilityLabel("Longer, 15 minutes")
            }

            VStack(spacing: 0) {
                row("Exact minutes") {
                    TextField("", text: $exactText, prompt: Text("e.g. 37").foregroundStyle(Theme.textSecondary))
                        .keyboardType(.numberPad)
                        .font(.dbMonoStrong)
                        .foregroundStyle(Theme.textPrimary)
                        .multilineTextAlignment(.trailing)
                        .focused($typing)
                        .frame(maxWidth: 120)
                        .accessibilityLabel("Exact minutes")
                        .onChange(of: exactText) { _, t in
                            let digits = String(t.filter(\.isNumber).prefix(3))
                            if digits != t { exactText = digits; return }
                            guard let n = Int(digits) else { return }
                            source = .exact
                            withAnimation(.easeOut(duration: 0.15)) { value = n }
                        }
                }
                Rectangle().fill(Theme.border.opacity(0.5)).frame(height: 1)
                row("Study until") {
                    DatePicker("Study until", selection: $until, displayedComponents: .hourAndMinute)
                        .labelsHidden()
                        .colorScheme(.dark)
                        .onChange(of: until) { _, t in
                            if settingUp { settingUp = false; return }
                            let c = Calendar.current.dateComponents([.hour, .minute], from: t)
                            source = .until
                            exactText = ""
                            typing = false
                            withAnimation(.easeOut(duration: 0.15)) {
                                value = SessionClock.minutesUntil(hour: c.hour ?? 0, minute: c.minute ?? 0, now: .now)
                            }
                        }
                }
            }
            .padding(.horizontal, Theme.Space.m)
            .background(Theme.surface, in: RoundedRectangle(cornerRadius: Theme.Radius.plate, style: .continuous))

            Text(caption)
                .font(.dbCaption)
                .foregroundStyle(issue == nil ? Theme.textSecondary : Theme.locked)
                .multilineTextAlignment(.center)
                .frame(minHeight: 20)

            Button("Use \(value) minutes") {
                minutes = value
                dismiss()
            }
            .buttonStyle(.plate)
            .disabled(issue != nil)
        }
        .padding(Theme.Space.l)
        .frame(maxHeight: .infinity, alignment: .top)
        .background(Theme.background.ignoresSafeArea())
        .presentationDetents([.large])
        .presentationBackground(Theme.background)
        .onAppear {
            value = minutes
            until = Date.now.addingTimeInterval(TimeInterval(minutes * 60))
        }
    }

    private var caption: String {
        switch issue {
        case .tooShort(let lo): return "At least \(lo) minutes. Shorter isn't a session."
        case .tooLong(let hi): return "Four hours max (\(hi) min). Even vaults need air."
        case nil:
            switch source {
            case .until:
                return "That's \(value) minutes from now. The clock starts when you lock in."
            default:
                let end = Date.now.addingTimeInterval(TimeInterval(value * 60))
                return "Lock in now and you're out at \(end.formatted(date: .omitted, time: .shortened))."
            }
        }
    }

    private func row<C: View>(_ label: String, @ViewBuilder control: () -> C) -> some View {
        HStack {
            Text(label)
                .font(.dbBody)
                .foregroundStyle(Theme.textPrimary)
            Spacer(minLength: Theme.Space.s)
            control()
        }
        .frame(minHeight: 52)
    }

    private func step(up: Bool) {
        typing = false
        exactText = ""
        source = .step
        withAnimation(.easeOut(duration: 0.15)) { value = SessionClock.stepped(value, up: up, debug: debug) }
        Haptics.shared.flapTick()
    }
}
