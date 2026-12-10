import Foundation
import SwiftData

extension Session {
    /// A finished session as a progress record; nil while active.
    var record: SessionRecord? {
        guard status != .active else { return nil }
        return SessionRecord(startedAt: startedAt, endedAt: endedAt ?? endsAt, minutes: focusedMinutes,
                             completed: status == .completed, breaksEarned: breaksEarned,
                             breaksUsed: breaksUsed, xp: xpAwarded)
    }
}

/// Everything Stats and the result screen show, computed from the store.
struct ProgressSnapshot: Equatable {
    var records: [SessionRecord]
    var cardScore: Int
    var now: Date

    var totals: Totals { Totals(records) }
    var level: Level { LevelRules.level(xp: totals.xp) }
    var streak: Int { StreakRules.current(records, now: now) }
    var longest: Int { StreakRules.longest(records) }
    var keptToday: Bool { StreakRules.keptToday(records, now: now) }
    var week: [DayTotal] { WeekRules.days(records, now: now) }
    var achievements: [AchievementState] { AchievementRules.evaluate(records, cardScore: cardScore) }

    @MainActor
    static func load(_ context: ModelContext, now: Date = .now, excluding: UUID? = nil) -> ProgressSnapshot {
        let sessions = (try? context.fetch(FetchDescriptor<Session>())) ?? []
        let records = sessions.filter { $0.id != excluding }.compactMap(\.record)
        let games = (try? context.fetch(FetchDescriptor<BreakGame>())) ?? []
        let cardScore = games
            .filter { ($0.session?.id != excluding) && (GameKind(rawValue: $0.kindRaw)?.usesCards ?? false) }
            .reduce(0) { $0 + $1.score }
        return ProgressSnapshot(records: records, cardScore: cardScore, now: now)
    }
}

/// What one session changed, for the result screen.
struct ProgressDelta: Equatable {
    var xp: Int
    var vaultBonus: Int
    var levelBefore: Level
    var levelAfter: Level
    var totalXP: Int
    var newAchievements: [Achievement]
    var streak: Int
    var leveledUp: Bool { levelAfter.number > levelBefore.number }
}
