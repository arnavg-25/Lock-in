import Foundation

/// How a study session actually locks the phone.
///
/// - Free Apple ID: `GuidedAccessLockProvider` (Phase 2). The user starts
///   Guided Access with a triple-click; the provider only observes it.
/// - Paid Apple Developer account: `ScreenTimeLockProvider` (Phase 5) applies
///   ManagedSettings shields through a DeviceActivity schedule.
///
/// Session logic talks to this protocol only, so Phase 5 swaps the provider
/// without touching session, timer or break code.
@MainActor
protocol LockProvider: AnyObject {
    /// Whether the phone is currently locked down by this provider.
    var isEngaged: Bool { get }

    /// Called once the user has committed (hold-to-confirm finished).
    /// Guided Access: shows the "Lock in" step and waits for the triple-click.
    /// Screen Time: applies shields immediately.
    func begin(sessionEndsAt: Date) async throws

    /// Normal end of a session (timer reached zero).
    func end() async

    /// Fires when the lock drops before the session ends (session is broken).
    var onLockLost: (@MainActor () -> Void)? { get set }

    /// Called on launch: clear anything stale left from a crash or a kill.
    func reconcile(activeSessionEndsAt: Date?) async
}
