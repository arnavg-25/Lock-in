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
        let broken = session.status == .broken
        let seed = session.id.hashValue
        VStack(spacing: Theme.Space.m) {
            HStack(spacing: Theme.Space.xs) {
                IconView(icon: broken ? .locked : .unlocked, size: 18, color: broken ? Theme.locked : Theme.unlocked)
                Text(broken ? "Broken" : "Vault open")
                    .dbLabelStyle()
                    .foregroundStyle(broken ? Theme.locked : Theme.unlocked)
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
private struct ProgressLedger: View {
    let delta: ProgressDelta
    let broken: Bool

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var fill: Double = 0

    var body: some View {
        let level = delta.levelAfter
        VStack(spacing: Theme.Space.s) {
            HStack(alignment: .firstTextBaseline) {
                Text(broken ? "+0 XP" : "+\(delta.xp) XP")
                    .font(.dbMonoStrong)
                    .foregroundStyle(broken ? Theme.textSecondary : Theme.verdigris)
                if delta.vaultBonus > 0 {
                    Text("incl. \(delta.vaultBonus) vault bonus")
                        .font(.dbCaption)
                        .foregroundStyle(Theme.textSecondary)
                }
                Spacer()
                Text(delta.leveledUp ? "Level up: \(level.number)" : "Level \(level.number)")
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
            ForEach(delta.newAchievements) { a in
                HStack(spacing: Theme.Space.xs) {
                    IconView(icon: .unlocked, size: 16, color: Theme.verdigris)
                    Text("Earned: ").font(.dbCallout).foregroundStyle(Theme.textSecondary)
                    + Text(a.title).font(.dbBodyStrong).foregroundStyle(Theme.textPrimary)
                    Spacer()
                }
                .accessibilityElement(children: .combine)
            }
        }
        .padding(Theme.Space.m)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: Theme.Radius.plate, style: .continuous))
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilityText)
        .task {
            let target = level.progress(xp: delta.totalXP)
            if reduceMotion { fill = target; return }
            fill = delta.leveledUp ? 0 : level.progress(xp: max(level.floor, delta.totalXP - delta.xp))
            try? await Task.sleep(for: .milliseconds(250))
            withAnimation(.easeOut(duration: 0.5)) { fill = target }
            if delta.leveledUp { Haptics.shared.clunk() }
        }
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
