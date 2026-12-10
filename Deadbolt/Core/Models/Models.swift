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

    @Relationship(deleteRule: .cascade, inverse: \Deck.course)
    var decks: [Deck] = []

    /// One deck per course for now; created on first use.
    var deck: Deck? { decks.first }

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

    @Relationship(deleteRule: .cascade, inverse: \BreakGame.session)
    var games: [BreakGame] = []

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

/// A course's flashcards.
@Model
final class Deck {
    @Attribute(.unique) var id: UUID
    var course: Course?
    var name: String

    @Relationship(deleteRule: .cascade, inverse: \Card.deck)
    var cards: [Card] = []

    init(course: Course?, name: String) {
        self.id = UUID()
        self.course = course
        self.name = name
    }
}

/// One index card. `box` is its Leitner box (1 new/missed ... 5 known).
@Model
final class Card {
    @Attribute(.unique) var id: UUID
    var deck: Deck?
    var front: String
    var back: String
    var box: Int
    var lastSeen: Date?
    var createdAt: Date

    init(front: String, back: String, deck: Deck? = nil) {
        self.id = UUID()
        self.deck = deck
        self.front = front
        self.back = back
        self.box = 1
        self.lastSeen = nil
        self.createdAt = .now
    }

    func record(knew: Bool, at time: Date = .now) {
        box = knew ? Leitner.promote(box) : Leitner.demote(box)
        lastSeen = time
    }
}

/// One break game played inside a session.
@Model
final class BreakGame {
    @Attribute(.unique) var id: UUID
    var session: Session?
    var kindRaw: String
    var score: Int
    var playedAt: Date

    init(session: Session?, kind: GameKind, score: Int, playedAt: Date = .now) {
        self.id = UUID()
        self.session = session
        self.kindRaw = kind.rawValue
        self.score = score
        self.playedAt = playedAt
    }

    var kind: GameKind? { GameKind(rawValue: kindRaw) }
}

extension Course {
    /// The course's deck, made on first use.
    func ensureDeck(in context: ModelContext) -> Deck {
        if let d = deck { return d }
        let d = Deck(course: self, name: name)
        context.insert(d)
        return d
    }
}

enum DeadboltSchema {
    static let models: [any PersistentModel.Type] = [Course.self, Session.self, Deck.self, Card.self, BreakGame.self]
}
