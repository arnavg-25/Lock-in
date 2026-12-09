import UIKit

/// The free-account lock: iOS Guided Access.
///
/// The app can't turn Guided Access on for an unsupervised phone, so the user
/// triple-clicks the side button. This provider only observes the public
/// `UIAccessibility` status and reports changes. No private API.
@MainActor
final class GuidedAccessLockProvider: LockProvider {
    var onEngagedChange: (@MainActor (Bool) -> Void)?
    private var observer: NSObjectProtocol?
    private var last: Bool

    init() {
        last = UIAccessibility.isGuidedAccessEnabled
        observer = NotificationCenter.default.addObserver(
            forName: UIAccessibility.guidedAccessStatusDidChangeNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.statusChanged() }
        }
    }

    var isEngaged: Bool { UIAccessibility.isGuidedAccessEnabled }
    var needsUserStep: Bool { true }

    private func statusChanged() {
        let now = isEngaged
        guard now != last else { return }
        last = now
        onEngagedChange?(now)
    }

    /// Re-read the status (the notification can be missed while suspended).
    func refresh() { statusChanged() }

    func arm(sessionEndsAt: Date) async throws {}
    func disarm() async {}
    func reconcile(activeSessionEndsAt: Date?) async {}
}

#if DEBUG
/// Simulator stand-in (Guided Access doesn't exist there). Launch with
/// `-simulateLock`: arming engages it after a short beat, like a triple-click.
@MainActor
final class SimulatedLockProvider: LockProvider {
    var onEngagedChange: (@MainActor (Bool) -> Void)?
    private(set) var isEngaged = false
    var needsUserStep: Bool { true }
    var autoEngage = true
    /// `-breakAfter N`: drop the lock N seconds in (a broken session).
    var breakAfter: Double?

    func arm(sessionEndsAt: Date) async throws {
        guard autoEngage else { return }
        try? await Task.sleep(for: .seconds(1.5))
        set(true)
        if let breakAfter {
            try? await Task.sleep(for: .seconds(breakAfter))
            set(false)
        }
    }

    func disarm() async { set(false) }
    func reconcile(activeSessionEndsAt: Date?) async {}

    func set(_ on: Bool) {
        guard on != isEngaged else { return }
        isEngaged = on
        onEngagedChange?(on)
    }
}
#endif
