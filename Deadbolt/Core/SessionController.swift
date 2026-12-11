import Foundation
import SwiftData
import UserNotifications

/// What the user committed to on the deposit slip.
struct SessionPlan: Equatable {
    var course: Course?
    var minutes: Int
    var breakEvery: Int
}

/// Runs the session lifecycle on top of a `LockProvider`:
/// slip dropped → lock in → locked → result.
///
/// The session doesn't exist until the lock engages, so backing out of the
/// lock-in step costs nothing. Once it exists there is no way to end it early
/// in the UI; dropping the lock before the end breaks it.
@MainActor
@Observable
final class SessionController {
    enum Phase: Equatable {
        case idle
        case lockIn(SessionPlan)
        case locked(Session)
        case result(Session)
    }

    private(set) var phase: Phase = .idle
    /// A break in progress inside the locked phase (nil = the countdown).
    var breakStage: BreakStage?
    /// What the last finished session changed (XP, level, achievements).
    private(set) var lastDelta: ProgressDelta?
    /// True between arming and the lock engaging (Lock-in step is waiting).
    private(set) var waitingForLock = false

    let lock: LockProvider
    private let context: ModelContext
    private var endTask: Task<Void, Never>?
    #if DEBUG
    /// `-sessionSeconds N` shortens every session (simulator screenshots).
    private let debugSeconds: Int? = {
        let a = ProcessInfo.processInfo.arguments
        guard let i = a.firstIndex(of: "-sessionSeconds"), a.indices.contains(i + 1) else { return nil }
        return Int(a[i + 1])
    }()
    #endif

    init(lock: LockProvider, context: ModelContext) {
        self.lock = lock
        self.context = context
        self.lock.onEngagedChange = { [weak self] on in self?.lockChanged(on) }
    }

    var isInSession: Bool { phase != .idle }

    // MARK: - Flow

    /// The slip landed in the chute.
    func commit(_ plan: SessionPlan) {
        guard phase == .idle else { return }
        SessionNotifications.requestPermission()
        if lock.isEngaged {
            // Already locked in (e.g. Guided Access was on): start right away.
            start(plan)
            return
        }
        phase = .lockIn(plan)
        waitingForLock = true
        Task {
            try? await lock.arm(sessionEndsAt: SessionClock.endsAt(start: .now, minutes: plan.minutes))
        }
    }

    /// Back out of the lock-in step. Nothing was started, nothing is lost.
    func cancelLockIn() {
        guard case .lockIn = phase else { return }
        waitingForLock = false
        phase = .idle
        Task { await lock.disarm() }
    }

    /// Leave the result screen.
    func dismissResult() {
        guard case .result = phase else { return }
        phase = .idle
    }

    private func start(_ plan: SessionPlan) {
        waitingForLock = false
        let session = Session(
            course: plan.course,
            plannedMinutes: plan.minutes,
            breakEveryMinutes: plan.breakEvery,
            startedAt: .now
        )
        #if DEBUG
        if let s = debugSeconds { session.endsAt = session.startedAt.addingTimeInterval(TimeInterval(s)) }
        #endif
        context.insert(session)
        try? context.save()
        SessionNotifications.scheduleEnd(for: session)
        phase = .locked(session)
        scheduleEnd(session)
    }

    private func lockChanged(_ engaged: Bool) {
        switch phase {
        case .lockIn(let plan) where engaged:
            start(plan)
        case .locked(let session) where !engaged:
            finish(session, SessionClock.statusOnLockLost(endsAt: session.endsAt, droppedAt: .now), at: .now)
        default:
            break
        }
    }

    private func scheduleEnd(_ session: Session) {
        endTask?.cancel()
        let endsAt = session.endsAt
        endTask = Task { [weak self] in
            let wait = endsAt.timeIntervalSinceNow
            if wait > 0 { try? await Task.sleep(for: .seconds(wait)) }
            guard !Task.isCancelled else { return }
            self?.tick()
        }
    }

    /// Re-check timestamps: on the end timer, on foregrounding, on launch.
    func tick() {
        if let gal = lock as? GuidedAccessLockProvider { gal.refresh() }
        guard case .locked(let session) = phase else { return }
        if SessionClock.status(endsAt: session.endsAt, now: .now) == .completed {
            finish(session, .completed, at: session.endsAt)
        }
    }

    private func finish(_ session: Session, _ status: SessionStatus, at time: Date) {
        endTask?.cancel()
        session.finish(status, at: time)
        let before = ProgressSnapshot.load(context, now: time, excluding: session.id)
        let gameXP = status == .completed
            ? session.games.reduce(0) { $0 + XPRules.breakGame(score: $1.score) } : 0
        session.xpAwarded = XPRules.award(minutes: session.focusedMinutes, completed: status == .completed,
                                          breaksEarned: session.breaksEarned, breaksUsed: session.breaksUsed) + gameXP
        try? context.save()
        let after = ProgressSnapshot.load(context, now: time)
        lastDelta = ProgressDelta(
            xp: session.xpAwarded,
            vaultBonus: status == .completed
                ? XPRules.vaultBonus(minutes: session.focusedMinutes, breaksEarned: session.breaksEarned, breaksUsed: session.breaksUsed) : 0,
            levelBefore: before.level, levelAfter: after.level, totalXP: after.totals.xp,
            gameXP: gameXP,
            shields: after.ledger.shields,
            newAchievements: AchievementRules.newlyEarned(before: before.achievements, after: after.achievements),
            streak: after.streak)
        if status == .broken { SessionNotifications.cancelEnd(for: session) }
        breakStage = nil
        phase = .result(session)
        Task { await lock.disarm() }
    }

    // MARK: - Breaks

    /// Spend a break on a game. Returns false if none is available.
    @discardableResult
    func startBreak(_ kind: GameKind) -> Bool {
        guard case .locked(let s) = phase else { return false }
        let elapsed = SessionClock.elapsed(startedAt: s.startedAt, endsAt: s.endsAt, now: .now)
        guard BreakRules.available(elapsed: elapsed, every: s.breakEveryMinutes, used: s.breaksUsed) > 0 else { return false }
        s.breaksUsed += 1
        try? context.save()
        return true
    }

    func recordBreak(_ kind: GameKind, score: Int) {
        guard case .locked(let s) = phase else { return }
        context.insert(BreakGame(session: s, kind: kind, score: score))
        try? context.save()
    }

    /// Cards for this session's course, for the card games.
    func sessionCards() -> [Card] {
        guard case .locked(let s) = phase else { return [] }
        return s.course?.deck?.cards ?? []
    }

    func save() { try? context.save() }

    // MARK: - Launch

    /// Pick up a session that was active when the app last ran.
    func restore() async {
        let activeRaw = SessionStatus.active.rawValue
        let descriptor = FetchDescriptor<Session>(predicate: #Predicate { $0.statusRaw == activeRaw })
        let active = (try? context.fetch(descriptor)) ?? []
        // Only the newest can be live; anything older is stale.
        let sorted = active.sorted { $0.startedAt > $1.startedAt }
        for stale in sorted.dropFirst() {
            stale.finish(.broken, at: stale.endedAt ?? .now)
        }
        await lock.reconcile(activeSessionEndsAt: sorted.first?.endsAt)
        if let s = sorted.first {
            let (status, endedAt) = SessionClock.reconcile(endsAt: s.endsAt, lockEngaged: lock.isEngaged, now: .now)
            if status == .active {
                phase = .locked(s)
                scheduleEnd(s)
            } else {
                finish(s, status, at: endedAt ?? .now)
            }
        }
        try? context.save()
    }
}

/// The local "vault open" notification. Guided Access holds notifications
/// back during the session; it shows when the user leaves.
enum SessionNotifications {
    static func requestPermission() {
        #if DEBUG
        // Screenshot runs shouldn't stop on the permission prompt.
        if ProcessInfo.processInfo.arguments.contains("-fixture") { return }
        #endif
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { _, _ in }
    }

    static func scheduleEnd(for session: Session) {
        let content = UNMutableNotificationContent()
        content.title = "Vault open"
        content.body = "\(session.courseName): \(session.plannedMinutes) minutes deposited. Triple-click to leave Guided Access."
        content.sound = .default
        let wait = max(1, session.endsAt.timeIntervalSinceNow)
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: wait, repeats: false)
        let request = UNNotificationRequest(identifier: id(session), content: content, trigger: trigger)
        UNUserNotificationCenter.current().add(request)
    }

    static func cancelEnd(for session: Session) {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [id(session)])
    }

    private static func id(_ session: Session) -> String { "session-end-\(session.id.uuidString)" }
}
