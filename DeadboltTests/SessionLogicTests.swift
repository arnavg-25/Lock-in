import Foundation
import Testing
@testable import Deadbolt

struct BreakRulesTests {
    @Test func defaultIsOnePerTwentyFiveMinutes() {
        #expect(BreakRules.defaultEvery == 25)
        #expect(BreakRules.breaksEarned(minutes: 24) == 0)
        #expect(BreakRules.breaksEarned(minutes: 25) == 1)
        #expect(BreakRules.breaksEarned(minutes: 45) == 1)
        #expect(BreakRules.breaksEarned(minutes: 90) == 3)
        #expect(BreakRules.breaksEarned(minutes: -5) == 0)
    }

    @Test func intervalIsConfigurable() {
        #expect(BreakRules.breaksEarned(minutes: 45, every: 15) == 3)
        #expect(BreakRules.breaksEarned(minutes: 45, every: 0) == 0)
    }

    @Test func breaksAccrueDuringSession() {
        #expect(BreakRules.available(elapsed: 0, every: 25, used: 0) == 0)
        #expect(BreakRules.available(elapsed: 25 * 60 - 1, every: 25, used: 0) == 0)
        #expect(BreakRules.available(elapsed: 25 * 60, every: 25, used: 0) == 1)
        #expect(BreakRules.available(elapsed: 50 * 60, every: 25, used: 1) == 1)
        #expect(BreakRules.available(elapsed: 50 * 60, every: 25, used: 5) == 0)
    }

    @Test func countdownToNextBreak() {
        let duration: TimeInterval = 45 * 60
        #expect(BreakRules.secondsUntilNext(elapsed: 0, every: 25, duration: duration) == 25 * 60)
        #expect(BreakRules.secondsUntilNext(elapsed: 10 * 60 + 30, every: 25, duration: duration) == 14 * 60 + 30)
        // The second break would land after the session ends.
        #expect(BreakRules.secondsUntilNext(elapsed: 26 * 60, every: 25, duration: duration) == nil)
    }

    @Test func slipLine() {
        #expect(BreakRules.earnedLine(minutes: 45) == "Earns 1 flashcard break of 30 s, one per 25 min.")
        #expect(BreakRules.earnedLine(minutes: 90, every: 30) == "Earns 3 flashcard breaks of 30 s, one per 30 min.")
        #expect(BreakRules.earnedLine(minutes: 20) == "No flashcard breaks: one is earned per 25 min.")
    }
}

struct SessionClockTests {
    let start = Date(timeIntervalSince1970: 1_800_000_000)
    var end: Date { SessionClock.endsAt(start: start, minutes: 45) }

    @Test func endIsStartPlusMinutes() {
        #expect(end.timeIntervalSince(start) == 45 * 60)
    }

    @Test func remainingAndElapsedClamp() {
        #expect(SessionClock.remaining(endsAt: end, now: start) == 45 * 60)
        #expect(SessionClock.remaining(endsAt: end, now: end.addingTimeInterval(99)) == 0)
        #expect(SessionClock.elapsed(startedAt: start, endsAt: end, now: start.addingTimeInterval(-5)) == 0)
        #expect(SessionClock.elapsed(startedAt: start, endsAt: end, now: end.addingTimeInterval(500)) == 45 * 60)
    }

    @Test func statusFromTimestamps() {
        #expect(SessionClock.status(endsAt: end, now: start.addingTimeInterval(60)) == .active)
        #expect(SessionClock.status(endsAt: end, now: end) == .completed)
    }

    @Test func droppingTheLockEarlyBreaksTheSession() {
        #expect(SessionClock.statusOnLockLost(endsAt: end, droppedAt: start.addingTimeInterval(600)) == .broken)
        #expect(SessionClock.statusOnLockLost(endsAt: end, droppedAt: end.addingTimeInterval(-11)) == .broken)
    }

    @Test func guidedAccessTimeLimitEndingABeatEarlyStillCompletes() {
        #expect(SessionClock.statusOnLockLost(endsAt: end, droppedAt: end.addingTimeInterval(-2)) == .completed)
        #expect(SessionClock.statusOnLockLost(endsAt: end, droppedAt: end.addingTimeInterval(30)) == .completed)
    }

    @Test func launchReconciliation() {
        let mid = start.addingTimeInterval(600)
        #expect(SessionClock.reconcile(endsAt: end, lockEngaged: true, now: mid) == (.active, nil))
        #expect(SessionClock.reconcile(endsAt: end, lockEngaged: false, now: mid) == (.broken, mid))
        let later = end.addingTimeInterval(3600)
        #expect(SessionClock.reconcile(endsAt: end, lockEngaged: false, now: later) == (.completed, end))
        #expect(SessionClock.reconcile(endsAt: end, lockEngaged: true, now: later) == (.completed, end))
    }

    @Test func stepsSnapToFifteenMinuteMarks() {
        #expect(SessionClock.stepped(45, up: true) == 60)
        #expect(SessionClock.stepped(45, up: false) == 30)
        #expect(SessionClock.stepped(37, up: true) == 45)
        #expect(SessionClock.stepped(37, up: false) == 30)
        #expect(SessionClock.stepped(15, up: false) == 15)
        #expect(SessionClock.stepped(240, up: true) == 240)
        #expect(SessionClock.stepped(15, up: false, debug: true) == 1)
        #expect(SessionClock.stepped(1, up: true, debug: true) == 15)
    }

    @Test func exactLengthLimits() {
        #expect(SessionClock.issue(for: 37) == nil)
        #expect(SessionClock.issue(for: 10) == .tooShort(min: 15))
        #expect(SessionClock.issue(for: 10, debug: true) == nil)
        #expect(SessionClock.issue(for: 241) == .tooLong(max: 240))
    }

    @Test func studyUntilAClockTime() {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "America/Chicago")!
        let now = cal.date(from: DateComponents(year: 2026, month: 12, day: 9, hour: 14, minute: 10, second: 30))!
        #expect(SessionClock.minutesUntil(hour: 15, minute: 0, now: now, calendar: cal) == 50)
        // A time that already passed means tomorrow.
        #expect(SessionClock.minutesUntil(hour: 14, minute: 0, now: now, calendar: cal) == 24 * 60 - 10)
    }
}

struct StudyDayTests {
    @Test func dayBoundaryIsChicagoMidnight() throws {
        // 2026-12-09 05:59 UTC is 23:59 on Dec 8 in Chicago (CST, UTC-6).
        let beforeMidnight = try #require(ISO8601DateFormatter().date(from: "2026-12-09T05:59:00Z"))
        let afterMidnight = try #require(ISO8601DateFormatter().date(from: "2026-12-09T06:01:00Z"))
        #expect(!StudyDay.isSameDay(beforeMidnight, afterMidnight))
        let start = StudyDay.start(of: afterMidnight)
        #expect(start == ISO8601DateFormatter().date(from: "2026-12-09T06:00:00Z"))
    }

    @Test func totals() {
        #expect(StudyDay.formatTotal(minutes: 0) == "0 m")
        #expect(StudyDay.formatTotal(minutes: 45) == "45 m")
        #expect(StudyDay.formatTotal(minutes: 60) == "1 h")
        #expect(StudyDay.formatTotal(minutes: 135) == "2 h 15 m")
    }
}

struct SessionCopyTests {
    @Test func linesAreStableAndSafeForAnySeed() {
        #expect(SessionCopy.brokenLine(seed: 3) == SessionCopy.brokenLine(seed: 3))
        _ = SessionCopy.brokenLine(seed: Int.min)
        _ = SessionCopy.completedLine(seed: Int.min, breaksEarned: 1, breaksUsed: 1)
        #expect(SessionCopy.completedLine(seed: 1, breaksEarned: 2, breaksUsed: 0) == "Zero breaks. Absolute vault.")
        // A session too short to earn a break doesn't get the bonus line.
        #expect(SessionCopy.completedLine(seed: 1, breaksEarned: 0, breaksUsed: 0) != "Zero breaks. Absolute vault.")
    }

    @Test func brokeAtReadsLikeAClock() {
        #expect(SessionCopy.brokeAt(elapsed: 12 * 60 + 4, plannedMinutes: 45) == "Broke out at 12:04 of 45:00.")
        #expect(SessionCopy.clock(3725) == "1:02:05")
    }
}

struct CourseNameTests {
    @Test func cleaning() {
        #expect(Course.cleanName("   ") == nil)
        #expect(Course.cleanName("  Bio 201 \n") == "Bio 201")
        #expect(Course.cleanName(String(repeating: "x", count: 60))?.count == Course.maxNameLength)
    }
}
