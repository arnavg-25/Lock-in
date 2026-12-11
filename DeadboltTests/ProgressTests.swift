import Foundation
import Testing
@testable import Deadbolt

/// Builds a Chicago-time date: day offset from a fixed Monday, at hour:minute.
private func at(_ day: Int, _ hour: Int = 15, _ minute: Int = 0) -> Date {
    var c = DateComponents()
    c.year = 2026; c.month = 11; c.day = 2 + day; c.hour = hour; c.minute = minute
    return StudyDay.calendar.date(from: c)!
}

private func done(_ day: Int, minutes: Int = 30, hour: Int = 15, earned: Int = 0, used: Int = 0) -> SessionRecord {
    SessionRecord(startedAt: at(day, hour), endedAt: at(day, hour).addingTimeInterval(Double(minutes) * 60),
                  minutes: minutes, completed: true, breaksEarned: earned, breaksUsed: used)
}

private func broke(_ day: Int) -> SessionRecord {
    SessionRecord(startedAt: at(day), endedAt: at(day, 15, 10), minutes: 10, completed: false)
}

struct XPTests {
    @Test func minutesWithVaultBonus() {
        #expect(XPRules.award(minutes: 60, completed: true, breaksEarned: 2, breaksUsed: 0) == 75)
        #expect(XPRules.award(minutes: 60, completed: true, breaksEarned: 2, breaksUsed: 1) == 60)
        #expect(XPRules.award(minutes: 20, completed: true, breaksEarned: 0, breaksUsed: 0) == 20)
        #expect(XPRules.award(minutes: 60, completed: false, breaksEarned: 2, breaksUsed: 0) == 0)
    }

    @Test func levelThresholds() {
        #expect(LevelRules.threshold(1) == 0)
        #expect(LevelRules.threshold(2) == 60)
        #expect(LevelRules.threshold(5) == 600)
        #expect(LevelRules.level(xp: 0).number == 1)
        #expect(LevelRules.level(xp: 59).number == 1)
        #expect(LevelRules.level(xp: 60).number == 2)
        #expect(LevelRules.level(xp: 600).number == 5)
        let l = LevelRules.level(xp: 120)
        #expect(l.toGo(xp: 120) == 60)
        #expect(abs(l.progress(xp: 120) - 0.5) < 0.001)
    }

    @Test func titles() {
        #expect(LevelRules.title(1) == "Intern")
        #expect(LevelRules.title(6) == "Keymaster")
        #expect(LevelRules.title(7) == "Deadbolt")
        #expect(LevelRules.title(8) == "Deadbolt II")
        #expect(LevelRules.title(10) == "Deadbolt IV")
    }

    @Test func breakGameXPIsSmall() {
        #expect(XPRules.breakGame(score: 0) == 0)
        #expect(XPRules.breakGame(score: 5) == 3)
        #expect(XPRules.breakGame(score: 60) == 10)
    }
}

struct StreakTests {
    @Test func countsBackFromToday() {
        let r = [done(0), done(1), done(2)]
        #expect(StreakRules.current(r, now: at(2, 20)) == 3)
    }

    @Test func todayNotYetDoneKeepsYesterdaysStreak() {
        let r = [done(0), done(1)]
        #expect(StreakRules.current(r, now: at(2, 9)) == 2)
        #expect(StreakRules.current(r, now: at(3, 9)) == 0)
    }

    @Test func brokenSessionsNeitherCountNorReset() {
        let r = [done(0), broke(1), done(1), broke(2)]
        #expect(StreakRules.current(r, now: at(2, 20)) == 2)
        #expect(StreakRules.current([done(0), broke(1)], now: at(1, 20)) == 1)
    }

    @Test func dayBoundaryIsChicago() {
        // 11:30 pm and 12:30 am are two Chicago days.
        let late = SessionRecord(startedAt: at(0, 23), endedAt: at(0, 23, 30), minutes: 30, completed: true)
        let early = SessionRecord(startedAt: at(1, 0), endedAt: at(1, 0, 30), minutes: 30, completed: true)
        #expect(StreakRules.current([late, early], now: at(1, 12)) == 2)
    }

    @Test func shieldEarnedAfterSevenDaysCoversAMissedDay() {
        let week = (0..<7).map { done($0) }
        // Day 7 missed, day 8 kept: the shield holds the run.
        let l = StreakRules.ledger(week + [done(8)], now: at(8, 20))
        #expect(l.current == 8)
        #expect(l.shields == 0)
        #expect(l.shielded.count == 1)
    }

    @Test func noShieldMeansReset() {
        let l = StreakRules.ledger([done(0), done(1), done(3)], now: at(3, 20))
        #expect(l.current == 1)
        #expect(l.shields == 0)
    }

    @Test func shieldsCapAtThree() {
        let l = StreakRules.ledger((0..<35).map { done($0) }, now: at(34, 20))
        #expect(l.current == 35)
        #expect(l.shields == StreakRules.maxShields)
    }

    @Test func longestRun() {
        let r = [done(0), done(1), done(2), done(4), done(5)]
        #expect(StreakRules.longest(r) == 3)
        #expect(StreakRules.longest([]) == 0)
    }
}

struct WeekAndTotalsTests {
    @Test func weekIsOldestFirstWithCompletedMinutes() {
        let r = [done(0, minutes: 45), done(6, minutes: 25), done(6, minutes: 30), broke(6)]
        let w = WeekRules.days(r, now: at(6, 20))
        #expect(w.count == 7)
        #expect(w.first?.minutes == 45)
        #expect(w.last?.minutes == 55)
    }

    @Test func totals() {
        let t = Totals([done(0, minutes: 60), done(1, minutes: 30), broke(2)])
        #expect(t.minutes == 90)
        #expect(t.completed == 2)
        #expect(t.broken == 1)
        #expect(t.keptPercent == 67)
        #expect(t.xp == 90)
        #expect(Totals([]).keptPercent == 0)
    }
}

struct AchievementTests {
    private func state(_ s: [AchievementState], _ a: Achievement) -> AchievementState {
        s.first { $0.achievement == a }!
    }

    @Test func firstDepositAndVault() {
        let s = AchievementRules.evaluate([done(0, minutes: 60, earned: 2, used: 0)], cardScore: 0)
        #expect(state(s, .firstBolt).earned)
        #expect(state(s, .zeroBreakHour).earned)
        #expect(!state(s, .longHaul).earned)
        let short = AchievementRules.evaluate([done(0, minutes: 30, earned: 1, used: 0)], cardScore: 0)
        #expect(!state(short, .zeroBreakHour).earned)
    }

    @Test func perfectMatch() {
        #expect(!state(AchievementRules.evaluate([done(0)], cardScore: 0, bestMatch: 7), .perfectMatch).earned)
        #expect(state(AchievementRules.evaluate([done(0)], cardScore: 0, bestMatch: 8), .perfectMatch).earned)
    }

    @Test func streaksDatedWhenReached() {
        let s = AchievementRules.evaluate((0..<5).map { done($0) }, cardScore: 0)
        #expect(state(s, .fiveDays).earnedAt == done(4).endedAt)
        #expect(state(s, .weekUnbroken).toGo == "2 days to go")
    }

    @Test func hoursToGoAndBackOnTheHorse() {
        let s = AchievementRules.evaluate([done(0, minutes: 240), broke(1), done(1, minutes: 60)], cardScore: 40)
        #expect(state(s, .tenHours).toGo == "5 h to go")
        #expect(state(s, .backOnTheHorse).earned)
        #expect(state(s, .longHaul).earned)
        #expect(state(s, .cardSharp).toGo == "60 to go")
    }

    @Test func clockAchievements() {
        let s = AchievementRules.evaluate([done(0, hour: 22), done(1, hour: 6)], cardScore: 0)
        #expect(state(s, .nightOwl).earned)
        #expect(state(s, .earlyBird).earned)
    }

    @Test func newlyEarned() {
        let before = AchievementRules.evaluate((0..<4).map { done($0) }, cardScore: 0)
        let after = AchievementRules.evaluate((0..<5).map { done($0) }, cardScore: 0)
        #expect(AchievementRules.newlyEarned(before: before, after: after) == [.fiveDays])
    }
}
