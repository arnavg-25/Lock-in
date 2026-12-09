import Foundation

/// How a study session actually locks the phone.
///
/// - Free Apple ID: `GuidedAccessLockProvider` (Phases 2–4). The user starts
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

    /// True when the user must do something outside the app to engage the
    /// lock (Guided Access: the triple-click). The app then shows "Lock in".
    var needsUserStep: Bool { get }

    /// Called whenever engagement changes (on: session starts; off early:
    /// session is broken).
    var onEngagedChange: (@MainActor (Bool) -> Void)? { get set }

    /// The user committed. Guided Access: nothing to do but wait for the
    /// triple-click. Screen Time: apply shields until `sessionEndsAt`.
    func arm(sessionEndsAt: Date) async throws

    /// The session ended normally or was abandoned before it started.
    func disarm() async

    /// Called on launch: clear anything stale left from a crash or a kill.
    func reconcile(activeSessionEndsAt: Date?) async
}
