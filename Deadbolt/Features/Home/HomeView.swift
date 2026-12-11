import SwiftData
import SwiftUI

/// Home: the night drop. Fill the deposit slip, drop it into the verdigris
/// chute, and the view descends into the vault.
///
/// The drop commits the session: the view descends into the vault, where the
/// lock-in step, the locked countdown and the result live (SessionStageView).
/// Long-press the wordmark for the hidden Design Lab.
struct HomeView: View {
    /// Coordinate space shared by the slip and the chute's mouth.
    nonisolated static let space = "home"

    @Environment(AppRouter.self) private var router
    @Environment(SessionController.self) private var controller
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicType

    @Query(sort: \Course.createdAt) private var courses: [Course]
    @Query(sort: \Session.startedAt, order: .reverse) private var sessions: [Session]
    @AppStorage("slip.course") private var courseID = ""
    @State private var showSettings = false
    @AppStorage(Onboarding.doneKey) private var onboarded = false
    @State private var showOnboarding = false
    @AppStorage("slip.minutes") private var minutes = 45
    @AppStorage("slip.breakEvery") private var breakEvery = BreakRules.defaultEvery
    @State private var showNewCourse = false
    @State private var showLength = false

    // The slip and its trip into the chute.
    @State private var drag: CGSize = .zero
    @State private var slipFrame: CGRect = .zero
    @State private var mouthFrame: CGRect = .zero
    @State private var stage: FeedStage = .rest
    @State private var wasReady = false
    @State private var thud = 0
    @State private var issueOffset: CGFloat = 0
    @State private var issueOpacity: Double = 1

    // The descent into the vault.
    @State private var descent: CGFloat = 0

    enum FeedStage { case rest, aligning, feeding, gone }

    var body: some View {
        GeometryReader { geo in
            let travel = geo.size.height + geo.safeAreaInsets.top + geo.safeAreaInsets.bottom
            ZStack {
                homeLayer
                    .offset(y: reduceMotion ? 0 : -travel * descent)
                    .opacity(reduceMotion ? 1 - descent : 1)
                    .allowsHitTesting(!controller.isInSession)
                    .accessibilityHidden(controller.isInSession)

                if controller.isInSession || descent > 0 {
                    SessionStageView()
                        .offset(y: reduceMotion ? 0 : travel * (1 - descent))
                        .opacity(reduceMotion ? descent : 1)
                }
            }
        }
        .background(Theme.background.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .onChange(of: controller.isInSession, initial: true) { _, inSession in
            inSession ? descend() : rise()
        }
        .sheet(isPresented: $showSettings) { SettingsSheet() }
        .fullScreenCover(isPresented: $showOnboarding) {
            OnboardingView {
                onboarded = true
                showOnboarding = false
            }
        }
        .onAppear(perform: checkOnboarding)
        .onChange(of: onboarded) { _, done in if !done { showOnboarding = true } }
        .sheet(isPresented: $showNewCourse) {
            NewCourseSheet(existing: courses) { courseID = $0.id.uuidString }
        }
        .sheet(isPresented: $showLength) {
            LengthSheet(minutes: $minutes)
        }
        #if DEBUG
        .task {
            // `-dropSlip` drops the slip on launch (screenshots of the vault).
            // `-showLength` opens the length sheet (screenshots).
            if ProcessInfo.processInfo.arguments.contains("-showLength") { showLength = true }
            // `-showSettings` opens Settings (screenshots).
            if ProcessInfo.processInfo.arguments.contains("-showSettings") { showSettings = true }
            guard ProcessInfo.processInfo.arguments.contains("-dropSlip") else { return }
            try? await Task.sleep(for: .milliseconds(600))
            drop()
        }
        #endif
    }

    // MARK: - Home layer

    @ViewBuilder
    private var homeLayer: some View {
        // Accessibility text sizes scroll; everything else is one fixed page,
        // so the drop's geometry never depends on a scroll position.
        Group {
            if dynamicType.isAccessibilitySize {
                ScrollView { homeContent }
                    .scrollBounceBehavior(.basedOnSize)
            } else {
                homeContent
            }
        }
        .coordinateSpace(.named(Self.space))
    }

    private var homeContent: some View {
        VStack(spacing: 0) {
            header
            // The slip and the chute travel as one unit, low on the screen,
            // so the drop happens where the thumb already is.
            Spacer(minLength: Theme.Space.l)
            slip
            Spacer(minLength: Theme.Space.xl).frame(maxHeight: Theme.Space.xxl)
            NightDepositoryChute(
                readiness: readiness,
                thud: thud,
                accessibilityText: course.map { "Drop the slip. Bolt \($0.name) for \(minutes) minutes." }
                    ?? "Drop the slip. Name a course first.",
                onMouthFrame: { mouthFrame = $0 },
                action: drop
            )
            .frame(maxWidth: .infinity)
            today
                .padding(.top, Theme.Space.l)
        }
        .padding(.horizontal, Theme.Space.l)
        .padding(.bottom, Theme.Space.m)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: Theme.Space.xxs) {
            HStack(alignment: .center) {
                Text("Deadbolt")
                    .font(.dbDisplay)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .foregroundStyle(Theme.verdigris)
                    .accessibilityAddTraits(.isHeader)
                    .onLongPressGesture(minimumDuration: 0.8) {
                        Haptics.shared.press()
                        router.path.append(.designLab(section: nil))
                    }
                    .accessibilityAction(named: "Open Design Lab") {
                        router.path.append(.designLab(section: nil))
                    }
                Spacer()
                Button {
                    showSettings = true
                } label: {
                    IconView(icon: .settings, size: 24)
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .accessibilityLabel("Settings")
                .accessibilityHint("Appearance and Guided Access help")
                Button {
                    router.path.append(.catalog)
                } label: {
                    IconView(icon: .drawer, size: 26)
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .accessibilityLabel("Card Catalog")
                .accessibilityHint("Your courses and flashcards")
            }
            streakButton
        }
        .padding(.top, Theme.Space.m)
    }

    /// First launch shows onboarding. Anyone who already has history skips it.
    private func checkOnboarding() {
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("-onboarding") { showOnboarding = true; return }
        #endif
        guard !onboarded else { return }
        let hasHistory = !sessions.isEmpty || courses.contains { $0.name != SampleDeck.courseName }
        if hasHistory { onboarded = true } else { showOnboarding = true }
    }

    /// Streak, under the wordmark. Verdigris once today's session keeps it; opens Stats.
    private var streakButton: some View {
        let records = sessions.compactMap(\.record)
        let now = Date.now
        let streak = StreakRules.current(records, now: now)
        let kept = StreakRules.keptToday(records, now: now)
        return Button {
            router.path.append(.stats)
        } label: {
            HStack(alignment: .firstTextBaseline, spacing: Theme.Space.xxs) {
                Text("\(streak)")
                    .font(.dbMonoStrong)
                    .foregroundStyle(kept ? Theme.verdigris : Theme.textPrimary)
                Text("day streak")
                    .font(.dbCallout)
                    .foregroundStyle(Theme.textSecondary)
                IconView(icon: .back, size: 12, color: Theme.textSecondary)
                    .rotationEffect(.degrees(180))
            }
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .accessibilityLabel("\(streak)-day streak")
        .accessibilityValue(kept ? "Today counts." : (streak > 0 ? "Finish a session today to keep it." : ""))
        .accessibilityHint("Opens Stats")
    }

    private var slip: some View {
        DepositSlip(
            courses: courses,
            course: course,
            onPickCourse: { c in
                courseID = c.id.uuidString
                Haptics.shared.flapTick()
            },
            onNewCourse: { showNewCourse = true },
            minutes: $minutes,
            breakEvery: $breakEvery,
            onCustomLength: { showLength = true }
        )
            .onGeometryChange(for: CGRect.self) { $0.frame(in: .named(Self.space)) } action: {
                // The transforms below wrap this reader, so the frame it sees
                // includes them. Only the slip at rest defines its home;
                // reading it mid-flight feeds the motion back into itself.
                if stage == .rest && drag == .zero && issueOffset == 0 { slipFrame = $0 }
            }
            .scaleEffect(feedScale, anchor: .bottom)
            .rotationEffect(slipRotation)
            .offset(slipOffset)
            .offset(y: issueOffset)
            .opacity(stage == .gone ? 0 : issueOpacity)
            // The chute's mouth swallows whatever passes below its centre line.
            .mask(alignment: .top) {
                Rectangle()
                    .frame(width: 4000, height: 200_000)
                    .offset(y: maskLine - 200_000)
            }
            .gesture(slipDrag)
            .zIndex(1)
            .accessibilityAction(named: "Drop in the night depository", drop)
    }

    /// The selected course, falling back to the newest one.
    private var course: Course? {
        courses.first { $0.id.uuidString == courseID } ?? courses.last
    }

    private var todayMinutes: Int {
        let now = Date.now
        return sessions
            .filter { $0.status == .completed && StudyDay.isSameDay($0.startedAt, now) }
            .reduce(0) { $0 + $1.focusedMinutes }
    }

    @ViewBuilder
    private var today: some View {
        let total = todayMinutes
        Group {
            if total == 0 {
                Text("Nothing in the vault today.")
                    .font(.dbCallout)
                    .foregroundStyle(Theme.textSecondary)
            } else {
                HStack(alignment: .firstTextBaseline, spacing: Theme.Space.xs) {
                    Text("Deposited today")
                        .dbLabelStyle()
                        .foregroundStyle(Theme.textSecondary)
                    Text(StudyDay.formatTotal(minutes: total))
                        .font(.dbMonoStrong)
                        .foregroundStyle(Theme.verdigris)
                }
                .accessibilityElement(children: .combine)
            }
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
    }

    // MARK: - Slip geometry

    private var slipCenter: CGPoint {
        CGPoint(x: slipFrame.midX + drag.width, y: slipFrame.midY + drag.height)
    }

    private var readiness: Double {
        guard stage == .rest, drag != .zero else { return 0 }
        return DropLogic.readiness(
            slipCenter: slipCenter,
            restingCenter: CGPoint(x: slipFrame.midX, y: slipFrame.midY),
            slipSize: slipFrame.size,
            mouth: mouthFrame
        )
    }

    private var scaleInMouth: CGFloat {
        DropLogic.feedScale(slipWidth: slipFrame.width, mouthWidth: mouthFrame.width)
    }

    private var feedScale: CGFloat { stage == .rest ? 1 : scaleInMouth }

    private var slipRotation: Angle {
        guard stage == .rest else { return .zero }
        // Resting tilt, and a little lean into the direction of the drag.
        return .degrees(-1.5 + max(-6, min(6, Double(drag.width) / 30)))
    }

    private var slipOffset: CGSize {
        switch stage {
        case .rest:
            return drag
        case .aligning:
            // Bottom edge at the mouth's centre line, centred over the slot.
            return CGSize(width: mouthFrame.midX - slipFrame.midX,
                          height: mouthFrame.midY - slipFrame.maxY)
        case .feeding, .gone:
            // All the way through: the top edge passes the centre line.
            return CGSize(width: mouthFrame.midX - slipFrame.midX,
                          height: mouthFrame.midY - slipFrame.maxY + slipFrame.height * scaleInMouth + 4)
        }
    }

    /// The mask's cut line in the slip's own coordinates.
    private var maskLine: CGFloat {
        switch stage {
        case .rest: return 100_000
        case .aligning, .feeding, .gone: return mouthFrame.midY - slipFrame.minY
        }
    }

    private var slipDrag: some Gesture {
        DragGesture(minimumDistance: 12, coordinateSpace: .named(Self.space))
            .onChanged { value in
                guard stage == .rest, !controller.isInSession else { return }
                drag = value.translation
                let ready = readiness >= 1
                if ready && !wasReady { Haptics.shared.flapTick() }
                wasReady = ready
            }
            .onEnded { value in
                guard stage == .rest, !controller.isInSession else { return }
                let now = CGPoint(x: slipFrame.midX + value.translation.width,
                                  y: slipFrame.midY + value.translation.height)
                let flung = CGPoint(x: slipFrame.midX + value.predictedEndTranslation.width,
                                    y: slipFrame.midY + value.predictedEndTranslation.height)
                if DropLogic.accepts(slipCenter: now, slipSize: slipFrame.size, mouth: mouthFrame)
                    || DropLogic.accepts(slipCenter: flung, slipSize: slipFrame.size, mouth: mouthFrame) {
                    drop()
                } else {
                    wasReady = false
                    withAnimation(.spring(duration: 0.45, bounce: 0.12)) { drag = .zero }
                }
            }
    }

    // MARK: - The drop

    private func drop() {
        guard stage == .rest, !controller.isInSession, mouthFrame.width > 0 else { return }
        wasReady = false
        guard course != nil else {
            // A slip with no course on it bounces back.
            withAnimation(.spring(duration: 0.45, bounce: 0.12)) { drag = .zero }
            showNewCourse = true
            return
        }
        if reduceMotion {
            withAnimation(.easeOut(duration: 0.2)) {
                drag = .zero
                stage = .gone
            }
            landed()
            return
        }
        // 1. The slip squares up over the slot (confident deceleration)...
        withAnimation(.timingCurve(0.16, 1, 0.3, 1, duration: 0.3)) {
            drag = .zero
            stage = .aligning
        } completion: {
            Haptics.shared.press()
            // 2. ...then the chute pulls it in (accelerating, like gravity).
            withAnimation(.timingCurve(0.5, 0, 0.75, 0.3, duration: 0.42)) {
                stage = .feeding
            } completion: {
                stage = .gone
                landed()
            }
        }
    }

    private func landed() {
        thud += 1
        Haptics.shared.flapTick()
        Sound.shared.play(.flapTick)
        controller.commit(SessionPlan(course: course, minutes: minutes, breakEvery: breakEvery))
    }

    private func descend() {
        guard descent == 0 else { return }
        let animation: Animation = reduceMotion
            ? .easeInOut(duration: 0.3)
            : .timingCurve(0.65, 0, 0.35, 1, duration: 0.8).delay(0.12)
        withAnimation(animation) { descent = 1 }
    }

    private func rise() {
        guard descent > 0 else {
            stage = .rest
            return
        }
        let animation: Animation = reduceMotion
            ? .easeInOut(duration: 0.3)
            : .timingCurve(0.65, 0, 0.35, 1, duration: 0.65)
        withAnimation(animation) { descent = 0 } completion: {
            // A fresh slip is issued: it settles into place from above.
            var quiet = Transaction()
            quiet.disablesAnimations = true
            withTransaction(quiet) {
                drag = .zero
                stage = .rest
                issueOffset = reduceMotion ? 0 : -36
                issueOpacity = 0
            }
            withAnimation(.timingCurve(0.16, 1, 0.3, 1, duration: 0.45)) {
                issueOffset = 0
                issueOpacity = 1
            }
        }
    }
}
