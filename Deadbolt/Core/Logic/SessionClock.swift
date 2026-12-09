import Foundation

/// A session's state, read from stored timestamps. Pure, unit-tested.
///
/// Timestamps are the only source of truth: nothing here depends on a running
/// timer, so a session survives backgrounding, screen lock and relaunch.
enum SessionStatus: String, Codable, Sendable {
    case active, completed, broken
}

enum SessionClock {
    /// The lock may drop this close to the end and still count as completed.
    /// Guided Access's own time limit starts a beat before our timer does.
    static let grace: TimeInterval = 10

    static let minMinutes = 15
    static let maxMinutes = 240

    static func endsAt(start: Date, minutes: Int) -> Date {
        start.addingTimeInterval(TimeInterval(minutes * 60))
    }

    static func remaining(endsAt: Date, now: Date) -> TimeInterval {
        max(0, endsAt.timeIntervalSince(now))
    }

    static func elapsed(startedAt: Date, endsAt: Date, now: Date) -> TimeInterval {
        min(max(0, now.timeIntervalSince(startedAt)), endsAt.timeIntervalSince(startedAt))
    }

    /// Status while the lock still holds.
    static func status(endsAt: Date, now: Date) -> SessionStatus {
        now >= endsAt ? .completed : .active
    }

    /// What dropping the lock at `droppedAt` means for the session.
    static func statusOnLockLost(endsAt: Date, droppedAt: Date) -> SessionStatus {
        droppedAt >= endsAt.addingTimeInterval(-grace) ? .completed : .broken
    }

    /// Launch-time reconciliation for a session stored as active.
    /// - Returns: the status it should have now, and when it ended (if it did).
    static func reconcile(endsAt: Date, lockEngaged: Bool, now: Date) -> (SessionStatus, Date?) {
        if now >= endsAt { return (.completed, endsAt) }
        if lockEngaged { return (.active, nil) }
        // The lock is gone and time remains: it was escaped (or the app was
        // killed outside the lock). That's a broken session.
        return (statusOnLockLost(endsAt: endsAt, droppedAt: now), now)
    }

    static let lengthStep = 15

    /// Shortest length allowed. Debug builds go down to 1 minute for testing.
    static func minLength(debug: Bool) -> Int { debug ? 1 : minMinutes }

    /// Shorter/Longer: snap to the next 15-minute mark in that direction,
    /// so 37 goes up to 45 and down to 30.
    static func stepped(_ minutes: Int, up: Bool, debug: Bool = false) -> Int {
        let lo = minLength(debug: debug)
        let next: Int
        if up {
            next = (minutes / lengthStep + 1) * lengthStep
        } else {
            let down = ((minutes - 1) / lengthStep) * lengthStep
            next = down < minMinutes ? lo : down
        }
        return min(maxMinutes, max(lo, next))
    }

    enum LengthIssue: Equatable { case tooShort(min: Int), tooLong(max: Int) }

    static func issue(for minutes: Int, debug: Bool = false) -> LengthIssue? {
        let lo = minLength(debug: debug)
        if minutes < lo { return .tooShort(min: lo) }
        if minutes > maxMinutes { return .tooLong(max: maxMinutes) }
        return nil
    }

    /// Whole minutes from `now` until the next occurrence of hour:minute
    /// (tomorrow if that time already passed today). Rounds up.
    static func minutesUntil(hour: Int, minute: Int, now: Date, calendar: Calendar = .current) -> Int {
        var target = calendar.date(bySettingHour: hour, minute: minute, second: 0, of: now) ?? now
        if target <= now { target = calendar.date(byAdding: .day, value: 1, to: target) ?? target }
        return Int((target.timeIntervalSince(now) / 60).rounded(.up))
    }
}

/// The study day ends at midnight in America/Chicago, wherever the phone is.
enum StudyDay {
    static let timeZone = TimeZone(identifier: "America/Chicago")!

    static var calendar: Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = timeZone
        return c
    }

    static func start(of date: Date) -> Date {
        calendar.startOfDay(for: date)
    }

    static func isSameDay(_ a: Date, _ b: Date) -> Bool {
        calendar.isDate(a, inSameDayAs: b)
    }

    /// "1 h 30 m", "45 m", "0 m".
    static func formatTotal(minutes: Int) -> String {
        let m = max(0, minutes)
        if m >= 60 {
            let rest = m % 60
            return rest == 0 ? "\(m / 60) h" : "\(m / 60) h \(rest) m"
        }
        return "\(m) m"
    }
}
