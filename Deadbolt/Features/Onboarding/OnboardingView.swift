import SwiftUI
import SwiftData

/// First launch, one opinionated pass: name a course → give it cards →
/// set up the lock → a 15-minute test bolt. No feature carousel.
struct OnboardingView: View {
    var onFinish: () -> Void

    enum Step: Int, CaseIterable { case course, cards, lock, test }

    @Environment(\.modelContext) private var context
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Query(sort: \Course.createdAt) private var courses: [Course]

    @AppStorage("slip.course") private var slipCourse = ""
    @AppStorage("slip.minutes") private var slipMinutes = 45
    @AppStorage("guidedAccess.setupSeen") private var setupSeen = false

    @State private var step: Step = .course
    @State private var name = ""
    @State private var course: Course?
    @State private var paste = ""
    @FocusState private var focused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Space.l) {
            progress
            Group {
                switch step {
                case .course: courseStep
                case .cards: cardsStep
                case .lock: lockStep
                case .test: testStep
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .transition(.asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity),
                                    removal: .opacity))
            .id(step)
        }
        .padding(.horizontal, Theme.Space.l)
        .padding(.top, Theme.Space.m)
        .background(Theme.background.ignoresSafeArea())
        .safeAreaInset(edge: .bottom, spacing: 0) { actions }
        #if DEBUG
        .onAppear {
            // `-onboardingStep N` (0–3) jumps to a step (screenshots).
            let a = ProcessInfo.processInfo.arguments
            if let i = a.firstIndex(of: "-onboardingStep"), i + 1 < a.count,
               let n = Int(a[i + 1]), let s = Step(rawValue: n) {
                course = courses.first { $0.name == "Biology 201" } ?? courses.first
                step = s
            }
        }
        #endif
    }

    // MARK: - Progress

    /// Four short bars: the sequence carries information (how much is left).
    private var progress: some View {
        HStack(spacing: Theme.Space.xxs) {
            ForEach(Step.allCases, id: \.self) { s in
                Capsule()
                    .fill(s.rawValue <= step.rawValue ? Theme.verdigris : Theme.surface)
                    .frame(height: 4)
            }
        }
        .accessibilityElement()
        .accessibilityLabel("Step \(step.rawValue + 1) of \(Step.allCases.count)")
    }

    private func heading(_ title: String, _ line: String) -> some View {
        VStack(alignment: .leading, spacing: Theme.Space.xs) {
            Text(title)
                .font(.dbTitle)
                .foregroundStyle(Theme.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
            Text(line)
                .font(.dbBody)
                .foregroundStyle(Theme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    // MARK: - Steps

    private var courseStep: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.Space.l) {
                heading("What are you studying?", "Every session is filed under a course. Start with the one you're behind on.")
                IndexCard(header: "First course", seed: 3) {
                    TextField("Course name", text: $name,
                              prompt: Text("e.g. Organic Chemistry").foregroundStyle(Theme.inkSecondary))
                        .font(.dbFillIn)
                        .foregroundStyle(Theme.ink)
                        .tint(Theme.verdigrisDeep)
                        .focused($focused)
                        .submitLabel(.next)
                        .onSubmit(next)
                        .padding(.vertical, Theme.Space.xs)
                        .accessibilityLabel("Course name")
                }
            }
        }
        .scrollIndicators(.hidden)
        .onAppear { focused = true }
    }

    private var cardsStep: some View {
        let r = CardImport.parse(paste, existingFronts: course?.deck?.cards.map(\.front) ?? [])
        return VStack(alignment: .leading, spacing: Theme.Space.m) {
            heading("Give it some cards", "Breaks are 30-second games built from this course's cards. Paste one per line: term :: definition.")
            ZStack(alignment: .topLeading) {
                TextEditor(text: $paste)
                    .font(.dbMono)
                    .foregroundStyle(Theme.ink)
                    .tint(Theme.verdigrisDeep)
                    .scrollContentBackground(.hidden)
                    .focused($focused)
                    .accessibilityLabel("Cards to import, one per line")
                if paste.isEmpty {
                    Text("Mitosis :: Cell division\nATP :: The cell's energy currency")
                        .font(.dbMono)
                        .foregroundStyle(Theme.inkSecondary)
                        .padding(.top, 8)
                        .padding(.leading, 5)
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                }
            }
            .padding(Theme.Space.s)
            .frame(minHeight: 140, maxHeight: .infinity)
            .background(ZStack { Theme.paper; PaperGrain(seed: 91) })
            .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.tight))
            .shadow(color: Theme.Light.cast, radius: Theme.Light.castRadius, y: Theme.Light.castY)
            Text(r.cards.isEmpty
                 ? "No cards yet? Brain games still work, and the catalog takes cards any time."
                 : "\(r.cards.count) card\(r.cards.count == 1 ? "" : "s") ready" + (r.rejected.isEmpty ? "." : ", \(r.rejected.count) line\(r.rejected.count == 1 ? "" : "s") skipped (no ::)."))
                .font(.dbCallout)
                .foregroundStyle(Theme.textSecondary)
                .monospacedDigit()
        }
    }

    private var lockStep: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.Space.l) {
                heading("Set up the lock", "Deadbolt locks the phone with Guided Access, built into iOS. Do this once, now.")
                IndexCard(header: "Guided Access, once", seed: 12, tilt: false) {
                    VStack(alignment: .leading, spacing: Theme.Space.s) {
                        setupStep(1, "Settings › Accessibility › Guided Access: turn it on.")
                        setupStep(2, "Passcode Settings › Set Guided Access Passcode.")
                        setupStep(3, "Same screen: turn Face ID off, so a glance can't let you out.")
                    }
                    .padding(.vertical, Theme.Space.xs)
                }
                VStack(alignment: .leading, spacing: Theme.Space.s) {
                    note("Calls and SOS: test first", "Notifications wait until you leave Guided Access. Whether calls ring through and Emergency SOS works hasn't been checked on a real iPhone yet. Your test bolt is the place to find out.")
                    note("Want it strict?", "Have a friend type the passcode. Then only the timer, or them, gets you out.")
                    note("Getting out", "When the vault opens: triple-click, enter the passcode, tap End. iOS doesn't let apps do this for you.")
                }
            }
            .padding(.bottom, Theme.Space.m)
        }
        .scrollIndicators(.hidden)
    }

    private var testStep: some View {
        VStack(alignment: .leading, spacing: Theme.Space.l) {
            heading("Try a 15-minute test bolt", "Your slip is filled in: \(course?.name ?? "your course"), 15 minutes. Drag it into the night depository, triple-click, and see how it feels.")
            HStack(alignment: .top, spacing: Theme.Space.s) {
                IconView(icon: .locked, size: 20, color: Theme.verdigris)
                Text("There's no end-early button. Leaving Guided Access before the timer ends breaks the session: no XP, and it's on the record.")
                    .font(.dbCallout)
                    .foregroundStyle(Theme.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .accessibilityElement(children: .combine)
            HStack(alignment: .top, spacing: Theme.Space.s) {
                IconView(icon: .timer, size: 20, color: Theme.verdigris)
                Text("While it's locked, have someone call you. If it doesn't ring, Guided Access is holding calls, and you can decide whether that's OK before a real session.")
                    .font(.dbCallout)
                    .foregroundStyle(Theme.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .accessibilityElement(children: .combine)
        }
    }

    private func setupStep(_ n: Int, _ text: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: Theme.Space.s) {
            Text("\(n)").font(.dbMonoStrong).foregroundStyle(Theme.verdigrisDeep)
            Text(text).font(.dbCallout).foregroundStyle(Theme.ink)
                .fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .combine)
    }

    private func note(_ title: String, _ text: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title).font(.dbBodyStrong).foregroundStyle(Theme.textPrimary)
            Text(text).font(.dbCallout).foregroundStyle(Theme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .combine)
    }

    // MARK: - Actions

    private var primaryTitle: String {
        switch step {
        case .course: return "File it"
        case .cards:
            let n = CardImport.parse(paste, existingFronts: []).cards.count
            return n > 0 ? "File \(n) card\(n == 1 ? "" : "s")" : "Skip for now"
        case .lock: return "It's set up"
        case .test: return "Fill the slip"
        }
    }

    private var primaryDisabled: Bool {
        step == .course && Course.cleanName(name) == nil
    }

    private var actions: some View {
        VStack(spacing: Theme.Space.xs) {
            Button(primaryTitle, action: next)
                .buttonStyle(step == .cards && CardImport.parse(paste, existingFronts: []).cards.isEmpty
                             ? .plate(.secondary) : .plate)
                .disabled(primaryDisabled)
            if step == .lock {
                Button("I'll do it at my first lock-in") { advance() }
                    .font(.dbBodyStrong)
                    .dynamicTypeSize(...DynamicTypeSize.accessibility1)
                    .foregroundStyle(Theme.verdigris)
                    .frame(minHeight: 44)
            }
        }
        .padding(.horizontal, Theme.Space.l)
        .padding(.top, Theme.Space.s)
        .padding(.bottom, Theme.Space.s)
        .background(Theme.background)
        .overlay(alignment: .top) {
            // A hard edge so scrolled notes read as "more above", not cut off.
            Rectangle().fill(Theme.surface).frame(height: 1)
        }
    }

    private func next() {
        switch step {
        case .course:
            guard let clean = Course.cleanName(name) else { return }
            if let existing = courses.first(where: { $0.name.caseInsensitiveCompare(clean) == .orderedSame }) {
                course = existing
            } else {
                let c = Course(name: clean)
                context.insert(c)
                course = c
            }
            try? context.save()
            Haptics.shared.clunk()
        case .cards:
            if let course {
                let r = CardImport.parse(paste, existingFronts: course.deck?.cards.map(\.front) ?? [])
                if !r.cards.isEmpty {
                    let deck = course.ensureDeck(in: context)
                    for c in r.cards { context.insert(Card(front: c.front, back: c.back, deck: deck)) }
                    try? context.save()
                    Haptics.shared.clunk()
                }
            }
        case .lock:
            setupSeen = true
        case .test:
            if let course { slipCourse = course.id.uuidString }
            slipMinutes = 15
            Haptics.shared.press()
            onFinish()
            return
        }
        advance()
    }

    private func advance() {
        focused = false
        guard let n = Step(rawValue: step.rawValue + 1) else { return }
        withAnimation(reduceMotion ? .easeOut(duration: 0.15) : .easeOut(duration: 0.25)) { step = n }
        if n == .cards { focused = true }
    }
}

enum Onboarding {
    static let doneKey = "onboarding.done"
}
