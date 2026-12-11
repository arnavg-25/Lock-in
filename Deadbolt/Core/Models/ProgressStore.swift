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
    var bestMatch: Int = 0
    var now: Date

    var totals: Totals { Totals(records) }
    var level: Level { LevelRules.level(xp: totals.xp) }
    var ledger: StreakRules.Ledger { StreakRules.ledger(records, now: now) }
    var streak: Int { ledger.current }
    var longest: Int { StreakRules.longest(records) }
    var keptToday: Bool { StreakRules.keptToday(records, now: now) }
    var week: [DayTotal] { WeekRules.days(records, now: now) }
    var achievements: [AchievementState] {
        AchievementRules.evaluate(records, cardScore: cardScore, bestMatch: bestMatch)
    }

    /// Card-game score total and best Match score, from the games played.
    static func gameTotals(_ games: [BreakGame], excluding: UUID? = nil) -> (cardScore: Int, bestMatch: Int) {
        var card = 0, match = 0
        for g in games where g.session?.id != excluding || excluding == nil {
            guard let kind = GameKind(rawValue: g.kindRaw) else { continue }
            if kind.usesCards { card += g.score }
            if kind == .match { match = max(match, g.score) }
        }
        return (card, match)
    }

    @MainActor
    static func load(_ context: ModelContext, now: Date = .now, excluding: UUID? = nil) -> ProgressSnapshot {
        let sessions = (try? context.fetch(FetchDescriptor<Session>())) ?? []
        let records = sessions.filter { $0.id != excluding }.compactMap(\.record)
        let games = (try? context.fetch(FetchDescriptor<BreakGame>())) ?? []
        let t = gameTotals(games, excluding: excluding)
        return ProgressSnapshot(records: records, cardScore: t.cardScore, bestMatch: t.bestMatch, now: now)
    }
}

/// What one session changed, for the result screen.
struct ProgressDelta: Equatable {
    var xp: Int
    var vaultBonus: Int
    var levelBefore: Level
    var levelAfter: Level
    var totalXP: Int
    var gameXP: Int = 0
    var shields: Int = 0
    var newAchievements: [Achievement]
    var streak: Int
    var leveledUp: Bool { levelAfter.number > levelBefore.number }
}
