import Foundation
import SwiftData

/// A course the student studies. Decks hang off it in Phase 3.
@Model
final class Course {
    @Attribute(.unique) var id: UUID
    var name: String
    /// A Theme token name; Phase 3 gives courses their own ink colours.
    var colorToken: String
    var createdAt: Date

    @Relationship(deleteRule: .nullify, inverse: \Session.course)
    var sessions: [Session] = []

    init(name: String, colorToken: String = "verdigris", createdAt: Date = .now) {
        self.id = UUID()
        self.name = name
        self.colorToken = colorToken
        self.createdAt = createdAt
    }

    static let maxNameLength = 40

    /// Trimmed, length-limited name, or nil if empty.
    static func cleanName(_ raw: String) -> String? {
        let t = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !t.isEmpty else { return nil }
        return String(t.prefix(maxNameLength))
    }
}

/// One study session. Start and end timestamps are the source of truth.
@Model
final class Session {
    @Attribute(.unique) var id: UUID
    var course: Course?
    /// Kept so history survives a course being deleted.
    var courseName: String
    var plannedMinutes: Int
    var breakEveryMinutes: Int
    var startedAt: Date
    var endsAt: Date
    var endedAt: Date?
    var statusRaw: String
    var breaksEarned: Int
    var breaksUsed: Int
    var xpAwarded: Int

    init(course: Course?, plannedMinutes: Int, breakEveryMinutes: Int, startedAt: Date) {
        self.id = UUID()
        self.course = course
        self.courseName = course?.name ?? "Unfiled"
        self.plannedMinutes = plannedMinutes
        self.breakEveryMinutes = breakEveryMinutes
        self.startedAt = startedAt
        self.endsAt = SessionClock.endsAt(start: startedAt, minutes: plannedMinutes)
        self.endedAt = nil
        self.statusRaw = SessionStatus.active.rawValue
        self.breaksEarned = 0
        self.breaksUsed = 0
        self.xpAwarded = 0
    }

    var status: SessionStatus {
        get { SessionStatus(rawValue: statusRaw) ?? .active }
        set { statusRaw = newValue.rawValue }
    }

    var duration: TimeInterval { endsAt.timeIntervalSince(startedAt) }

    /// Minutes actually focused (up to the end, or to the break-out).
    var focusedMinutes: Int {
        let end = endedAt ?? endsAt
        return Int(SessionClock.elapsed(startedAt: startedAt, endsAt: endsAt, now: end) / 60)
    }

    /// Close the session with a final status at `time`.
    func finish(_ status: SessionStatus, at time: Date) {
        self.status = status
        self.endedAt = min(time, endsAt)
        let elapsed = SessionClock.elapsed(startedAt: startedAt, endsAt: endsAt, now: time)
        self.breaksEarned = BreakRules.earnedSoFar(elapsed: elapsed, every: breakEveryMinutes)
    }
}

enum DeadboltSchema {
    static let models: [any PersistentModel.Type] = [Course.self, Session.self]
}
