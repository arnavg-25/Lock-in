import Foundation

/// How flashcard breaks are earned. Pure, unit-tested.
///
/// Every full X focused minutes (default 25, chosen before a session) earns
/// one ~30-second break, and a break is a flashcard mini-game built from your
/// own cards: the only thing the phone offers mid-session is more studying.
/// Breaks accrue while the session runs; they are not handed out up front.
enum BreakRules {
    static let defaultEvery = 25
    /// Choices offered on the deposit slip.
    static let everyOptions = [15, 20, 25, 30, 45]

    /// Debug builds add a 1-minute interval for on-device break testing.
    static var menuOptions: [Int] {
        #if DEBUG
        [1] + everyOptions
        #else
        everyOptions
        #endif
    }
    static let breakSeconds = 30

    /// Breaks a whole session of `minutes` would earn by its end.
    static func breaksEarned(minutes: Int, every: Int = defaultEvery) -> Int {
        guard every > 0 else { return 0 }
        return max(0, minutes) / every
    }

    /// Breaks earned so far, `elapsed` seconds into a session.
    static func earnedSoFar(elapsed: TimeInterval, every: Int) -> Int {
        guard every > 0, elapsed > 0 else { return 0 }
        return Int(elapsed) / (every * 60)
    }

    /// Breaks the user can take right now.
    static func available(elapsed: TimeInterval, every: Int, used: Int) -> Int {
        max(0, earnedSoFar(elapsed: elapsed, every: every) - used)
    }

    /// Seconds until the next break is earned, or nil if the session ends first.
    static func secondsUntilNext(elapsed: TimeInterval, every: Int, duration: TimeInterval) -> Int? {
        guard every > 0 else { return nil }
        let period = every * 60
        let next = (earnedSoFar(elapsed: elapsed, every: every) + 1) * period
        guard TimeInterval(next) < duration else { return nil }
        return Int((TimeInterval(next) - max(0, elapsed)).rounded(.up))
    }

    /// One line for the deposit slip, e.g. "Earns 1 flashcard break of 30 s, one per 25 min."
    static func earnedLine(minutes: Int, every: Int = defaultEvery) -> String {
        let n = breaksEarned(minutes: minutes, every: every)
        switch n {
        case 0: return "No flashcard breaks: one is earned per \(every) min."
        case 1: return "Earns 1 flashcard break of \(breakSeconds) s, one per \(every) min."
        default: return "Earns \(n) flashcard breaks of \(breakSeconds) s, one per \(every) min."
        }
    }
}
