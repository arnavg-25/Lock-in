import Foundation

/// Copy for session outcomes. Pure so the lines can be tested and picked
/// deterministically (same session, same line).
enum SessionCopy {
    static let brokenLines = [
        "That's not a break, that's a getaway.",
        "The vault noticed.",
        "Escaped. Your feed thanks you. Your grades don't.",
        "Bold move. Wrong direction.",
        "The flashcards will remember this.",
    ]

    static let completedLines = [
        "Vault open. Go stretch.",
        "Deposited. Interest accrues in your brain.",
        "Clean run. The vault approves.",
        "Done. Your feed can have you back.",
    ]

    static func brokenLine(seed: Int) -> String {
        brokenLines[Int(UInt(bitPattern: seed) % UInt(brokenLines.count))]
    }

    static func completedLine(seed: Int, breaksEarned: Int, breaksUsed: Int) -> String {
        if breaksEarned > 0 && breaksUsed == 0 { return "Zero breaks. Absolute vault." }
        return completedLines[Int(UInt(bitPattern: seed) % UInt(completedLines.count))]
    }

    /// "Broke out at 12:04 of 45:00."
    static func brokeAt(elapsed: TimeInterval, plannedMinutes: Int) -> String {
        "Broke out at \(clock(Int(elapsed))) of \(clock(plannedMinutes * 60))."
    }

    static func clock(_ seconds: Int) -> String {
        let s = max(0, seconds)
        let h = s / 3600, m = (s % 3600) / 60, sec = s % 60
        if h > 0 { return String(format: "%d:%02d:%02d", h, m, sec) }
        return String(format: "%d:%02d", m, sec)
    }
}
