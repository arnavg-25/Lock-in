import Foundation

/// A finished session, reduced to what progress needs. Pure, so it can be tested.
struct SessionRecord: Sendable, Equatable {
    var startedAt: Date
    var endedAt: Date
    var minutes: Int
    var completed: Bool
    var breaksEarned: Int
    var breaksUsed: Int
    var xp: Int

    init(startedAt: Date, endedAt: Date, minutes: Int, completed: Bool,
         breaksEarned: Int = 0, breaksUsed: Int = 0, xp: Int? = nil) {
        self.startedAt = startedAt
        self.endedAt = endedAt
        self.minutes = minutes
        self.completed = completed
        self.breaksEarned = breaksEarned
        self.breaksUsed = breaksUsed
        self.xp = xp ?? XPRules.award(minutes: minutes, completed: completed,
                                      breaksEarned: breaksEarned, breaksUsed: breaksUsed)
    }
}

// MARK: - XP and levels

enum XPRules {
    /// 1 XP per minute of a completed session, +25% when breaks were earned
    /// and none were spent. A broken session earns nothing.
    static func award(minutes: Int, completed: Bool, breaksEarned: Int, breaksUsed: Int) -> Int {
        guard completed, minutes > 0 else { return 0 }
        let bonus = breaksEarned > 0 && breaksUsed == 0 ? minutes / 4 : 0
        return minutes + bonus
    }

    static func vaultBonus(minutes: Int, breaksEarned: Int, breaksUsed: Int) -> Int {
        breaksEarned > 0 && breaksUsed == 0 ? minutes / 4 : 0
    }

    /// Break games pay a little: half the score, at most 10. Forfeited if the session breaks.
    static func breakGame(score: Int) -> Int {
        min(10, max(0, score + 1) / 2)
    }
}

struct Level: Equatable, Sendable {
    let number: Int
    let floor: Int
    let next: Int

    var title: String { LevelRules.title(number) }
    /// 0...1 progress from this level's floor to the next.
    func progress(xp: Int) -> Double {
        guard next > floor else { return 1 }
        return min(1, max(0, Double(xp - floor) / Double(next - floor)))
    }
    func toGo(xp: Int) -> Int { max(0, next - xp) }
}

enum LevelRules {
    /// XP needed to reach `level`: 0, 60, 180, 360, 600, 900 … (each step 60 more).
    static func threshold(_ level: Int) -> Int {
        let l = max(1, level)
        return 30 * (l - 1) * l
    }

    static func level(xp: Int) -> Level {
        var n = 1
        while threshold(n + 1) <= xp { n += 1 }
        return Level(number: n, floor: threshold(n), next: threshold(n + 1))
    }

    static let titles = ["Intern", "Clerk", "Archivist", "Librarian", "Vault Keeper", "Keymaster", "Deadbolt"]

    /// Past the last title: Deadbolt II, III, IV …
    static func title(_ level: Int) -> String {
        let l = max(1, level)
        if l <= titles.count { return titles[l - 1] }
        return "Deadbolt " + roman(l - titles.count + 1)
    }

    static func roman(_ n: Int) -> String {
        let table: [(Int, String)] = [(1000, "M"), (900, "CM"), (500, "D"), (400, "CD"), (100, "C"), (90, "XC"),
                                      (50, "L"), (40, "XL"), (10, "X"), (9, "IX"), (5, "V"), (4, "IV"), (1, "I")]
        var n = n, out = ""
        for (v, s) in table { while n >= v { out += s; n -= v } }
        return out
    }
}

// MARK: - Streaks

enum StreakRules {
    /// Chicago days with at least one completed session.
    static func days(_ records: [SessionRecord], calendar: Calendar = StudyDay.calendar) -> Set<Date> {
        Set(records.filter(\.completed).map { calendar.startOfDay(for: $0.endedAt) })
    }

    /// A shield is earned for every 7 kept days in a run (at most this many held).
    static let maxShields = 3

    struct Ledger: Equatable, Sendable {
        var current = 0
        var shields = 0
        /// Missed days a shield covered.
        var shielded: Set<Date> = []
    }

    /// Replays every day from the first kept one up to `now`. A kept day adds to
    /// the run and every 7th earns a shield; a missed day (before today) spends a
    /// shield if one is held, otherwise the run resets. Today can't be missed yet.
    static func ledger(_ records: [SessionRecord], now: Date, calendar: Calendar = StudyDay.calendar) -> Ledger {
        let set = days(records, calendar: calendar)
        let today = calendar.startOfDay(for: now)
        guard var day = set.min(), day <= today else { return Ledger() }
        var l = Ledger()
        var kept = 0
        while day <= today {
            if set.contains(day) {
                l.current += 1
                kept += 1
                if kept % 7 == 0 { l.shields = min(maxShields, l.shields + 1) }
            } else if day < today {
                if l.current > 0 && l.shields > 0 {
                    l.shields -= 1
                    l.shielded.insert(day)
                } else {
                    l.current = 0
                    kept = 0
                    l.shields = 0
                }
            }
            guard let next = calendar.date(byAdding: .day, value: 1, to: day) else { break }
            day = next
        }
        return l
    }

    /// Kept days in the current run (shielded days hold it, they don't add to it).
    static func current(_ records: [SessionRecord], now: Date, calendar: Calendar = StudyDay.calendar) -> Int {
        ledger(records, now: now, calendar: calendar).current
    }

    static func longest(_ records: [SessionRecord], calendar: Calendar = StudyDay.calendar) -> Int {
        let sorted = days(records, calendar: calendar).sorted()
        var best = 0, run = 0
        var last: Date?
        for d in sorted {
            if let last, calendar.date(byAdding: .day, value: 1, to: last) == d { run += 1 } else { run = 1 }
            best = max(best, run)
            last = d
        }
        return best
    }

    /// Whether today already keeps the streak.
    static func keptToday(_ records: [SessionRecord], now: Date, calendar: Calendar = StudyDay.calendar) -> Bool {
        days(records, calendar: calendar).contains(calendar.startOfDay(for: now))
    }
}

// MARK: - Week chart

struct DayTotal: Identifiable, Equatable, Sendable {
    let day: Date
    let minutes: Int
    var id: Date { day }
}

enum WeekRules {
    /// Completed minutes for each of the last `count` Chicago days, oldest first.
    static func days(_ records: [SessionRecord], now: Date, count: Int = 7,
                     calendar: Calendar = StudyDay.calendar) -> [DayTotal] {
        let today = calendar.startOfDay(for: now)
        return (0..<count).reversed().compactMap { back in
            guard let day = calendar.date(byAdding: .day, value: -back, to: today) else { return nil }
            let minutes = records
                .filter { $0.completed && calendar.isDate($0.endedAt, inSameDayAs: day) }
                .reduce(0) { $0 + $1.minutes }
            return DayTotal(day: day, minutes: minutes)
        }
    }
}

// MARK: - Totals

struct Totals: Equatable, Sendable {
    var minutes = 0
    var completed = 0
    var broken = 0
    var xp = 0

    /// Share of sessions kept to the end, 0...100.
    var keptPercent: Int {
        let all = completed + broken
        return all == 0 ? 0 : Int((Double(completed) / Double(all) * 100).rounded())
    }

    init(_ records: [SessionRecord]) {
        for r in records {
            xp += r.xp
            if r.completed { completed += 1; minutes += r.minutes } else { broken += 1 }
        }
    }
}

// MARK: - Achievements

enum Achievement: String, CaseIterable, Identifiable, Sendable {
    case firstBolt, zeroBreakHour, longHaul, fiveDays, weekUnbroken,
         tenHours, fiftyHours, nightOwl, earlyBird, backOnTheHorse, cardSharp, perfectMatch, levelFive

    var id: String { rawValue }

    var title: String {
        switch self {
        case .firstBolt: "First bolt"
        case .zeroBreakHour: "Zero-break hour"
        case .longHaul: "Long haul"
        case .fiveDays: "Five-day streak"
        case .weekUnbroken: "Week unbroken"
        case .tenHours: "10 hours locked"
        case .fiftyHours: "50 hours locked"
        case .nightOwl: "Night owl"
        case .earlyBird: "Opening bell"
        case .backOnTheHorse: "Back in the vault"
        case .cardSharp: "Card sharp"
        case .perfectMatch: "Perfect match"
        case .levelFive: "Vault keeper"
        }
    }

    /// What it takes, said plainly.
    var detail: String {
        switch self {
        case .firstBolt: "Finish your first session."
        case .zeroBreakHour: "Finish an hour or more and use none of the breaks you earned."
        case .longHaul: "Finish a session of 2 hours or more."
        case .fiveDays: "Keep a 5-day streak."
        case .weekUnbroken: "Keep a 7-day streak."
        case .tenHours: "Bank 10 hours in total."
        case .fiftyHours: "Bank 50 hours in total."
        case .nightOwl: "Finish a session started after 10 pm."
        case .earlyBird: "Finish a session started before 7 am."
        case .backOnTheHorse: "Finish a session right after breaking one."
        case .cardSharp: "Score 100 in card games."
        case .perfectMatch: "Clear two Match boards in one break."
        case .levelFive: "Reach level 5."
        }
    }
}

struct AchievementState: Identifiable, Equatable, Sendable {
    let achievement: Achievement
    let earnedAt: Date?
    /// For locked ones with a measurable target: "6 h to go", "2 days to go".
    let toGo: String?
    var id: String { achievement.id }
    var earned: Bool { earnedAt != nil }
}

enum AchievementRules {
    /// Replays history oldest first, so each achievement gets the date it was first met.
    static func evaluate(_ records: [SessionRecord], cardScore: Int, cardScoreAt: Date? = nil,
                         bestMatch: Int = 0, bestMatchAt: Date? = nil,
                         calendar: Calendar = StudyDay.calendar) -> [AchievementState] {
        var earned: [Achievement: Date] = [:]
        func mark(_ a: Achievement, _ d: Date) { if earned[a] == nil { earned[a] = d } }

        var minutes = 0, xp = 0
        var lastBroken = false
        var seen: [SessionRecord] = []
        for r in records.sorted(by: { $0.endedAt < $1.endedAt }) {
            seen.append(r)
            xp += r.xp
            if LevelRules.level(xp: xp).number >= 5 { mark(.levelFive, r.endedAt) }
            guard r.completed else { lastBroken = true; continue }
            mark(.firstBolt, r.endedAt)
            if r.minutes >= 60 && r.breaksEarned > 0 && r.breaksUsed == 0 { mark(.zeroBreakHour, r.endedAt) }
            if r.minutes >= 120 { mark(.longHaul, r.endedAt) }
            if lastBroken { mark(.backOnTheHorse, r.endedAt) }
            lastBroken = false
            minutes += r.minutes
            if minutes >= 600 { mark(.tenHours, r.endedAt) }
            if minutes >= 3000 { mark(.fiftyHours, r.endedAt) }
            let hour = calendar.component(.hour, from: r.startedAt)
            if hour >= 22 { mark(.nightOwl, r.endedAt) }
            if hour < 7 { mark(.earlyBird, r.endedAt) }
            let streak = StreakRules.current(seen, now: r.endedAt, calendar: calendar)
            if streak >= 5 { mark(.fiveDays, r.endedAt) }
            if streak >= 7 { mark(.weekUnbroken, r.endedAt) }
        }
        if bestMatch >= 2 * 4 { mark(.perfectMatch, bestMatchAt ?? records.map(\.endedAt).max() ?? .distantPast) }
        if cardScore >= 100 { mark(.cardSharp, cardScoreAt ?? records.map(\.endedAt).max() ?? .distantPast) }

        let longest = StreakRules.longest(records, calendar: calendar)
        return Achievement.allCases.map { a in
            let toGo: String? = {
                switch a {
                case .tenHours: return hoursToGo(600 - minutes)
                case .fiftyHours: return hoursToGo(3000 - minutes)
                case .fiveDays: return daysToGo(5 - longest)
                case .weekUnbroken: return daysToGo(7 - longest)
                case .cardSharp: return "\(max(0, 100 - cardScore)) to go"
                case .levelFive: return "\(max(0, LevelRules.threshold(5) - xp)) XP to go"
                case .longHaul, .firstBolt, .zeroBreakHour, .nightOwl, .earlyBird, .backOnTheHorse, .perfectMatch:
                    return nil
                }
            }()
            return AchievementState(achievement: a, earnedAt: earned[a], toGo: earned[a] == nil ? toGo : nil)
        }
    }

    private static func hoursToGo(_ m: Int) -> String {
        let m = max(0, m)
        return m >= 60 ? "\(Int((Double(m) / 60).rounded(.up))) h to go" : "\(m) min to go"
    }

    private static func daysToGo(_ d: Int) -> String {
        let d = max(1, d)
        return d == 1 ? "1 day to go" : "\(d) days to go"
    }

    /// Achievements newly earned by the latest session.
    static func newlyEarned(before: [AchievementState], after: [AchievementState]) -> [Achievement] {
        let had = Set(before.filter(\.earned).map(\.achievement))
        return after.filter { $0.earned && !had.contains($0.achievement) }.map(\.achievement)
    }
}
