import SwiftUI

/// Home: the night drop. Fill the deposit slip, drop it into the copper
/// chute, and the view descends into the vault.
///
/// Phase 1: the drop leads into a session *preview* (door bolts, flaps count).
/// Phase 2 wires the real lock, persistence and the no-exit rules.
/// Long-press the wordmark for the hidden Design Lab.
struct HomeView: View {
    /// Coordinate space shared by the slip and the chute's mouth.
    static let space = "home"

    @Environment(AppRouter.self) private var router
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var course = SampleCourses.all[0]
    @State private var minutes = 45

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
    @State private var session: PreviewSession?
    @State private var descent: CGFloat = 0

    enum FeedStage { case rest, aligning, feeding, gone }

    var body: some View {
        GeometryReader { geo in
            let travel = geo.size.height + geo.safeAreaInsets.top + geo.safeAreaInsets.bottom
            ZStack {
                homeLayer
                    .offset(y: reduceMotion ? 0 : -travel * descent)
                    .opacity(reduceMotion ? 1 - descent : 1)
                    .allowsHitTesting(session == nil)
                    .accessibilityHidden(session != nil)

                if let session {
                    VaultPreviewView(session: session, onEnd: endPreview)
                        .offset(y: reduceMotion ? 0 : travel * (1 - descent))
                        .opacity(reduceMotion ? descent : 1)
                }
            }
        }
        .background(Theme.background.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        #if DEBUG
        .task {
            // `-dropSlip` drops the slip on launch (screenshots of the vault).
            guard ProcessInfo.processInfo.arguments.contains("-dropSlip") else { return }
            try? await Task.sleep(for: .milliseconds(600))
            drop()
        }
        #endif
    }

    // MARK: - Home layer

    private var homeLayer: some View {
        // At large accessibility sizes the page no longer fits: scroll
        // instead of truncating.
        ViewThatFits(in: .vertical) {
            homeContent
            ScrollView { homeContent }
                .scrollBounceBehavior(.basedOnSize)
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
                accessibilityText: "Drop the slip. Bolt \(course) for \(minutes) minutes.",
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
        HStack(alignment: .firstTextBaseline) {
            Text("Deadbolt")
                .font(.dbDisplay)
                .foregroundStyle(Theme.copper)
                .accessibilityAddTraits(.isHeader)
                .onLongPressGesture(minimumDuration: 0.8) {
                    Haptics.shared.press()
                    router.path.append(.designLab(section: nil))
                }
                .accessibilityAction(named: "Open Design Lab") {
                    router.path.append(.designLab(section: nil))
                }
            Spacer()
        }
        .padding(.top, Theme.Space.m)
    }

    private var slip: some View {
        DepositSlip(course: $course, minutes: $minutes, courses: SampleCourses.all)
            // Layout frame: read before any visual transform below.
            .onGeometryChange(for: CGRect.self) { $0.frame(in: .named(Self.space)) } action: {
                slipFrame = $0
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

    private var today: some View {
        Text("Nothing in the vault today.")
            .font(.dbCallout)
            .foregroundStyle(Theme.textSecondary)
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
                guard stage == .rest, session == nil else { return }
                drag = value.translation
                let ready = readiness >= 1
                if ready && !wasReady { Haptics.shared.flapTick() }
                wasReady = ready
            }
            .onEnded { value in
                guard stage == .rest, session == nil else { return }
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
        guard stage == .rest, session == nil, mouthFrame.width > 0 else { return }
        wasReady = false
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
        session = PreviewSession(course: course, minutes: minutes, start: .now)
        let descend: Animation = reduceMotion
            ? .easeInOut(duration: 0.3)
            : .timingCurve(0.65, 0, 0.35, 1, duration: 0.8).delay(0.12)
        withAnimation(descend) { descent = 1 }
    }

    private func endPreview() {
        let rise: Animation = reduceMotion
            ? .easeInOut(duration: 0.3)
            : .timingCurve(0.65, 0, 0.35, 1, duration: 0.65)
        withAnimation(rise) { descent = 0 } completion: {
            session = nil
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
