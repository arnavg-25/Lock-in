import SwiftUI

/// Below Home: the vault. One stage for the whole session so the door
/// carries through every step: open while you lock in, bolting when Guided
/// Access starts, stepping back for the countdown, unbolting at the end.
struct SessionStageView: View {
    @Environment(SessionController.self) private var controller
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var width: CGFloat = 0
    /// The door has finished bolting and stepped back: show the countdown.
    @State private var settled = false
    /// The flaps cascade from zeros after the door settles.
    @State private var showTime = false

    var body: some View {
        VStack(spacing: 0) {
            Spacer(minLength: Theme.Space.l)

            VaultDoor(isBolted: isLocked, onSettled: doorSettled)
                .frame(width: doorSize, height: doorSize)
                .animation(reduceMotion ? .easeOut(duration: 0.2) : .spring(duration: 0.7, bounce: 0), value: doorSize)
                .accessibilityElement()
                .accessibilityLabel(isLocked ? "Vault bolted" : "Vault open")

            content
                .padding(.top, Theme.Space.l)
                .id(phaseKey)
                .transition(.opacity.combined(with: .offset(y: reduceMotion ? 0 : 16)))
        }
        .padding(.horizontal, Theme.Space.l)
        .padding(.bottom, Theme.Space.m)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .onGeometryChange(for: CGFloat.self) { $0.size.width - 2 * Theme.Space.l } action: { width = $0 }
        .background(Theme.background)
        .animation(.easeOut(duration: 0.3), value: phaseKey)
        .onAppear {
            // Restored straight into a running session: no ceremony.
            if isLocked { settled = true; showTime = true }
        }
    }

    // MARK: - Phase

    private var isLocked: Bool {
        if case .locked = controller.phase { return true }
        return false
    }

    private var phaseKey: String {
        switch controller.phase {
        case .idle: "idle"
        case .lockIn: "lockIn"
        case .locked: settled ? "locked" : "bolting"
        case .result: "result"
        }
    }

    private var doorSize: CGFloat {
        switch controller.phase {
        case .idle, .lockIn: return min(200, max(110, width * 0.42))
        case .locked:
            if controller.breakStage != nil { return 64 }
            return settled ? 112 : min(260, max(120, width * 0.7))
        case .result: return 112
        }
    }

    private func doorSettled(_ bolted: Bool) {
        if bolted {
            withAnimation(reduceMotion ? .easeOut(duration: 0.2) : .spring(duration: 0.7, bounce: 0)) {
                settled = true
            } completion: {
                showTime = true
            }
        } else {
            settled = false
            showTime = false
        }
    }

    @ViewBuilder
    private var content: some View {
        switch controller.phase {
        case .idle:
            Spacer()
        case .lockIn(let plan):
            LockInPanel(plan: plan, onCancel: controller.cancelLockIn)
        case .locked(let session):
            if settled {
                LockedPanel(session: session, width: width, showTime: showTime)
            } else {
                VStack {
                    Text("Bolting…")
                        .font(.dbBody)
                        .foregroundStyle(Theme.textSecondary)
                    Spacer()
                }
            }
        case .result(let session):
            ResultPanel(session: session, onDone: controller.dismissResult)
        }
    }
}

// MARK: - Locked

/// The locked screen: countdown, course, breaks. Exactly one control.
private struct LockedPanel: View {
    let session: Session
    let width: CGFloat
    let showTime: Bool

    @Environment(SessionController.self) private var controller
    private var breakStage: BreakStage? {
        get { controller.breakStage }
        nonmutating set { controller.breakStage = newValue }
    }

    var body: some View {
        if let breakStage {
            BreakView(
                stage: breakStage,
                cards: controller.sessionCards(),
                courseName: session.courseName,
                onPick: { kind in
                    guard controller.startBreak(kind) else { self.breakStage = nil; return }
                    Haptics.shared.clunk()
                    withAnimation(.easeOut(duration: 0.2)) { self.breakStage = .playing(kind) }
                },
                onCancel: { withAnimation(.easeOut(duration: 0.2)) { self.breakStage = nil } },
                onEnd: { kind, score in
                    controller.recordBreak(kind, score: score)
                    withAnimation(.easeOut(duration: 0.2)) { self.breakStage = .result(kind, score: score) }
                },
                onDone: { withAnimation(.easeOut(duration: 0.2)) { self.breakStage = nil } }
            )
            .transition(.opacity)
        } else {
            clock
                .transition(.opacity)
                #if DEBUG
                .onAppear(perform: debugOpenBreak)
                #endif
        }
    }

    #if DEBUG
    private func debugOpenBreak() {
        let args = ProcessInfo.processInfo.arguments
        guard let i = args.firstIndex(of: "-breakGame"), breakStage == nil else { return }
        let value = i + 1 < args.count ? args[i + 1] : "picker"
        if let kind = GameKind(rawValue: value) {
            if args.contains("-breakResult") { breakStage = .result(kind, score: 7) }
            else { _ = controller.startBreak(kind); breakStage = .playing(kind) }
        } else {
            breakStage = .picking
        }
    }
    #endif

    private var clock: some View {
        TimelineView(.periodic(from: session.startedAt, by: 1)) { context in
            let now = context.date
            let left = Int(SessionClock.remaining(endsAt: session.endsAt, now: now).rounded(.up))
            let elapsed = SessionClock.elapsed(startedAt: session.startedAt, endsAt: session.endsAt, now: now)
            let available = BreakRules.available(elapsed: elapsed, every: session.breakEveryMinutes, used: session.breaksUsed)
            let next = BreakRules.secondsUntilNext(elapsed: elapsed, every: session.breakEveryMinutes, duration: session.duration)

            VStack(spacing: Theme.Space.m) {
                Text(session.courseName)
                    .font(.dbFillIn)
                    .foregroundStyle(Theme.textPrimary)
                    .lineLimit(2)
                    .multilineTextAlignment(.center)

                let real = CountdownFormat.flapString(seconds: left)
                let text = showTime ? real : String(real.map { $0.isNumber ? "0" : $0 })
                SplitFlapDisplay(
                    text: text,
                    cellHeight: SplitFlapDisplay.cellHeight(fitting: real, width: max(1, width), maxHeight: 118),
                    accessibilityText: CountdownFormat.spoken(seconds: left)
                ) { index in
                    if index == real.count - 4 { Haptics.shared.flapTick() }
                }

                Text("Bolted. See you in \(session.plannedMinutes).")
                    .font(.dbBody)
                    .foregroundStyle(Theme.textSecondary)

                Spacer(minLength: Theme.Space.l)

                breaks(available: available, next: next)
            }
        }
    }

    @ViewBuilder
    private func breaks(available: Int, next: Int?) -> some View {
        VStack(spacing: Theme.Space.s) {
            HStack(spacing: Theme.Space.xs) {
                IconView(icon: .cards, size: 18, color: available > 0 ? Theme.verdigris : Theme.textSecondary)
                Text("Breaks available: ")
                    .font(.dbBody)
                    .foregroundStyle(Theme.textPrimary)
                + Text("\(available)")
                    .font(.dbMonoStrong)
                    .foregroundStyle(Theme.textPrimary)
            }
            .accessibilityElement(children: .combine)

            Button("Take a break") {
                withAnimation(.easeOut(duration: 0.2)) { breakStage = .picking }
            }
            .buttonStyle(.plate)
            .disabled(available == 0)
            .accessibilityHint(available == 0 ? hint(next) : "Pick a 30-second game.")

            Group {
                if available == 0 {
                    Text(hint(next))
                } else {
                    Text("Break earned. 30 seconds, one game, then back in.")
                }
            }
            .font(.dbCaption)
            .foregroundStyle(Theme.textSecondary)
            .multilineTextAlignment(.center)
            .monospacedDigit()
        }
    }

    private func hint(_ next: Int?) -> String {
        guard let next else { return "No more breaks this session. Finish strong." }
        return "Next break in \(SessionCopy.clock(next))."
    }
}

// MARK: - Result

private struct ResultPanel: View {
    let session: Session
    let onDone: () -> Void
    @Environment(SessionController.self) private var controller

    var body: some View {
        ViewThatFits(in: .vertical) {
            content
            ScrollView(showsIndicators: false) { content }
        }
    }

    private var content: some View {
        let broken = session.status == .broken
        let seed = session.id.hashValue
        return VStack(spacing: Theme.Space.m) {
            HStack(spacing: Theme.Space.xs) {
                IconView(icon: broken ? .locked : .unlocked, size: 18, color: broken ? Theme.locked : Theme.unlocked)
                Text(broken ? "Broken" : "Vault open")
                    .dbLabelStyle()
                    .foregroundStyle(broken ? Theme.locked : Theme.unlocked)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .accessibilityElement(children: .combine)

            Text(broken ? SessionCopy.brokenLine(seed: seed)
                        : SessionCopy.completedLine(seed: seed, breaksEarned: session.breaksEarned, breaksUsed: session.breaksUsed))
                .font(.dbTitle)
                .foregroundStyle(Theme.textPrimary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)

            Group {
                if broken {
                    Text(SessionCopy.brokeAt(
                        elapsed: SessionClock.elapsed(startedAt: session.startedAt, endsAt: session.endsAt, now: session.endedAt ?? .now),
                        plannedMinutes: session.plannedMinutes
                    ) + " No credit.")
                } else {
                    Text("\(session.courseName): \(session.focusedMinutes) min deposited.")
                }
            }
            .font(.dbBody)
            .foregroundStyle(Theme.textSecondary)
            .multilineTextAlignment(.center)
            .monospacedDigit()
            .fixedSize(horizontal: false, vertical: true)

            if let delta = controller.lastDelta {
                ProgressLedger(delta: delta, broken: broken)
                    .padding(.top, Theme.Space.xs)
            }

            Spacer(minLength: Theme.Space.l)

            if UIAccessibility.isGuidedAccessEnabled {
                Text("To leave: triple-click the side button, enter your Guided Access passcode, then tap **End** at the top left. iOS doesn't let apps end it for you.")
                    .font(.dbCallout)
                    .foregroundStyle(Theme.textPrimary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Button("Back to the slip", action: onDone)
                .buttonStyle(.plate)
        }
    }
}

// MARK: - Progress ledger

/// What this session paid: XP, the level bar, and anything newly earned.
struct ProgressLedger: View {
    let delta: ProgressDelta
    let broken: Bool

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var fill: Double = 0
    @State private var stamped = false
    @State private var drawerOpen = false
    @State private var shake: CGFloat = 0

    var body: some View {
        let level = delta.levelAfter
        VStack(spacing: Theme.Space.s) {
            HStack(alignment: .firstTextBaseline) {
                Text(broken ? "+0 XP" : "+\(delta.xp) XP")
                    .font(.dbMonoStrong)
                    .foregroundStyle(broken ? Theme.textSecondary : Theme.verdigris)
                if let note = bonusNote {
                    Text(note)
                        .font(.dbCaption)
                        .foregroundStyle(Theme.textSecondary)
                        .lineLimit(2)
                }
                Spacer()
                Text("Level \(level.number)")
                    .font(.dbBodyStrong)
                    .foregroundStyle(delta.leveledUp ? Theme.verdigris : Theme.textPrimary)
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Theme.recess)
                    Capsule().fill(Theme.verdigris).frame(width: max(6, geo.size.width * fill))
                }
            }
            .frame(height: 6)
            .accessibilityHidden(true)
            HStack {
                Text(level.title)
                    .font(.dbCaption)
                    .foregroundStyle(Theme.textSecondary)
                Spacer()
                Text("\(level.toGo(xp: delta.totalXP)) XP to level \(level.number + 1)")
                    .font(.dbCaption)
                    .foregroundStyle(Theme.textSecondary)
                    .monospacedDigit()
            }
            if delta.leveledUp {
                LevelPlate(level: level, stamped: stamped, reduceMotion: reduceMotion)
            }
            if !delta.newAchievements.isEmpty {
                AchievementDrawer(achievements: delta.newAchievements, open: drawerOpen)
            }
        }
        .padding(Theme.Space.m)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: Theme.Radius.plate, style: .continuous))
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilityText)
        .modifier(Shake(amount: shake))
        .task {
            let target = level.progress(xp: delta.totalXP)
            if reduceMotion {
                fill = target; stamped = true; drawerOpen = true
                if delta.leveledUp { Haptics.shared.clunk() }
                return
            }
            fill = delta.leveledUp ? 0 : level.progress(xp: max(level.floor, delta.totalXP - delta.xp))
            try? await Task.sleep(for: .milliseconds(250))
            withAnimation(.easeOut(duration: 0.5)) { fill = target }
            if delta.leveledUp {
                try? await Task.sleep(for: .milliseconds(450))
                // The plate drops in hard (180 ms), then the panel jolts once.
                withAnimation(.easeIn(duration: 0.18)) { stamped = true }
                try? await Task.sleep(for: .milliseconds(170))
                Haptics.shared.clunk()
                withAnimation(.linear(duration: 0.28)) { shake = 1 }
            }
            if !delta.newAchievements.isEmpty {
                try? await Task.sleep(for: .milliseconds(delta.leveledUp ? 300 : 450))
                withAnimation(.spring(duration: 0.45, bounce: 0.15)) { drawerOpen = true }
            }
        }
    }

    private var bonusNote: String? {
        var bits: [String] = []
        if delta.vaultBonus > 0 { bits.append("\(delta.vaultBonus) vault bonus") }
        if delta.gameXP > 0 { bits.append("\(delta.gameXP) from games") }
        return bits.isEmpty ? nil : "incl. " + bits.joined(separator: ", ")
    }

    private var accessibilityText: String {
        var parts = [broken ? "No XP." : "Plus \(delta.xp) XP."]
        parts.append(delta.leveledUp ? "Level up to \(delta.levelAfter.number), \(delta.levelAfter.title)."
                                      : "Level \(delta.levelAfter.number), \(delta.levelAfter.title).")
        parts.append("\(delta.levelAfter.toGo(xp: delta.totalXP)) XP to the next level.")
        for a in delta.newAchievements { parts.append("Earned \(a.title).") }
        return parts.joined(separator: " ")
    }
}

// MARK: - Juice

/// A level-up is a plate stamped onto the panel: it lands from above at
/// scale, hard, with one jolt. Reduce Motion: it's simply there.
private struct LevelPlate: View {
    let level: Level
    let stamped: Bool
    let reduceMotion: Bool

    var body: some View {
        HStack(spacing: Theme.Space.xs) {
            Text("LEVEL \(level.number)")
                .font(.dbMonoStrong)
            Rectangle().fill(Theme.onAccent.opacity(0.5)).frame(width: 1, height: 16)
            Text(level.title)
                .font(.dbHeading)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .foregroundStyle(Theme.onAccent)
        .padding(.horizontal, Theme.Space.m)
        .padding(.vertical, Theme.Space.xs)
        .frame(maxWidth: .infinity)
        .background(Theme.verdigris, in: RoundedRectangle(cornerRadius: 4, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 4, style: .continuous)
                .strokeBorder(Theme.verdigrisDeep, lineWidth: Theme.Stroke.regular)
        )
        .overlay(alignment: .leading) { rivet.padding(.leading, 6) }
        .overlay(alignment: .trailing) { rivet.padding(.trailing, 6) }
        .scaleEffect(stamped || reduceMotion ? 1 : 1.35)
        .opacity(stamped ? 1 : 0)
        .accessibilityHidden(true)
    }

    private var rivet: some View {
        Circle().fill(Theme.verdigrisDeep).frame(width: 5, height: 5)
    }
}

/// New achievements slide up out of a catalog drawer, one card each.
private struct AchievementDrawer: View {
    let achievements: [Achievement]
    let open: Bool

    var body: some View {
        VStack(spacing: 0) {
            VStack(spacing: Theme.Space.xxs) {
                ForEach(Array(achievements.enumerated()), id: \.element) { i, a in
                    HStack(spacing: Theme.Space.xs) {
                        IconView(icon: .unlocked, size: 16, color: Theme.verdigrisDeep)
                        Text(a.title)
                            .font(.dbBodyStrong)
                            .foregroundStyle(Theme.ink)
                        Spacer(minLength: 0)
                        Text("FILED")
                            .font(.dbCaption)
                            .tracking(1.5)
                            .foregroundStyle(Theme.inkSecondary)
                    }
                    .padding(.horizontal, Theme.Space.s)
                    .padding(.vertical, Theme.Space.xs)
                    .background(Theme.paper)
                    .overlay(alignment: .top) {
                        Rectangle().fill(Theme.cardHeaderRule).frame(height: 1).padding(.top, 2)
                    }
                    .offset(y: open ? 0 : 60 + CGFloat(i) * 20)
                }
            }
            .padding(.horizontal, Theme.Space.xs)
            .padding(.top, Theme.Space.xs)
            .frame(maxWidth: .infinity)
            .clipped()
            // The drawer front: a steel lip the cards rise out of.
            Rectangle()
                .fill(Theme.border)
                .frame(height: 6)
        }
        .background(Theme.recess, in: RoundedRectangle(cornerRadius: 3))
        .accessibilityHidden(true)
    }
}

/// One horizontal jolt, decaying. `amount` animates 0 → 1.
private struct Shake: GeometryEffect {
    var amount: CGFloat
    var animatableData: CGFloat {
        get { amount }
        set { amount = newValue }
    }
    func effectValue(size: CGSize) -> ProjectionTransform {
        let x = sin(amount * .pi * 6) * 5 * (1 - amount)
        return ProjectionTransform(CGAffineTransform(translationX: x, y: 0))
    }
}
