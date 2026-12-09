/// How flashcard breaks are earned. Pure, unit-tested.
///
/// Every full 15 focused minutes earns one ~30-second break, and a break is
/// a flashcard mini-game built from your own cards: the only thing the phone
/// offers mid-session is more studying.
enum BreakRules {
    static let minutesPerBreak = 15
    static let breakSeconds = 30

    static func breaksEarned(minutes: Int) -> Int {
        max(0, minutes) / minutesPerBreak
    }

    /// One line for the deposit slip, e.g. "Earns 3 flashcard breaks of 30 s."
    static func earnedLine(minutes: Int) -> String {
        let n = breaksEarned(minutes: minutes)
        switch n {
        case 0: return "Too short to earn a flashcard break."
        case 1: return "Earns 1 flashcard break of \(breakSeconds) s, one per \(minutesPerBreak) min."
        default: return "Earns \(n) flashcard breaks of \(breakSeconds) s, one per \(minutesPerBreak) min."
        }
    }
}
