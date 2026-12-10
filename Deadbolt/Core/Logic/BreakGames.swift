import Foundation

/// The six break games. Pure rules only; views drive them. Every game lasts
/// `BreakRules.breakSeconds` and ends straight back at the lock screen.
enum GameKind: String, CaseIterable, Codable, Sendable, Identifiable {
    case rapidFire, trueFalse, match, lockPick, combination, ledger

    var id: String { rawValue }

    var title: String {
        switch self {
        case .rapidFire: "Rapid Fire"
        case .trueFalse: "True or False"
        case .match: "Match"
        case .lockPick: "Lock Pick"
        case .combination: "Combination"
        case .ledger: "Ledger"
        }
    }

    var blurb: String {
        switch self {
        case .rapidFire: "Flip a card. Knew it or didn't."
        case .trueFalse: "Is that the right back? Streaks multiply."
        case .match: "Pair four fronts with their backs."
        case .lockPick: "Stop the dial in the notch."
        case .combination: "Repeat the dial's growing sequence."
        case .ledger: "Quick sums. Pick the right total."
        }
    }

    /// Card games study your own deck; the rest rest your brain.
    var usesCards: Bool { [.rapidFire, .trueFalse, .match].contains(self) }

    static let minCards = 4

    /// Why a game can't run right now, or nil if it can.
    func unavailableReason(cardCount: Int) -> String? {
        guard usesCards, cardCount < Self.minCards else { return nil }
        return cardCount == 0 ? "Needs cards in this course" : "Needs \(Self.minCards) cards, has \(cardCount)"
    }
}

// MARK: - True or False

enum TrueFalseRules {
    struct Round: Equatable {
        var cardIndex: Int
        var shownBack: String
        var isTrue: Bool
    }

    /// Pair the card's front with its own back half the time, otherwise with
    /// a different card's back.
    static func round(cardIndex: Int, backs: [String], using rng: inout some RandomNumberGenerator) -> Round {
        let own = backs[cardIndex]
        let others = backs.indices.filter { $0 != cardIndex && backs[$0] != own }
        if others.isEmpty || Bool.random(using: &rng) {
            return Round(cardIndex: cardIndex, shownBack: own, isTrue: true)
        }
        let j = others.randomElement(using: &rng)!
        return Round(cardIndex: cardIndex, shownBack: backs[j], isTrue: false)
    }

    /// x1, x2, x3, x4: every three in a row steps the multiplier up.
    static func multiplier(streak: Int) -> Int { min(4, 1 + max(0, streak) / 3) }
}

// MARK: - Match

enum MatchRules {
    static let pairs = 4

    /// Shuffled backs for a board of fronts (indices into the dealt cards).
    static func shuffledBacks(count: Int, using rng: inout some RandomNumberGenerator) -> [Int] {
        Array(0..<count).shuffled(using: &rng)
    }
}

// MARK: - Lock Pick

enum LockPickRules {
    /// Notch half-width in degrees; tightens as you pick more locks.
    static func tolerance(level: Int) -> Double { max(7, 16 - Double(level) * 1.5) }

    /// Dial speed in degrees per second; speeds up per lock.
    static func speed(level: Int) -> Double { min(420, 150 + Double(level) * 30) }

    /// Smallest angular distance, wrapping around 360.
    static func distance(_ a: Double, _ b: Double) -> Double {
        let d = abs((a - b).truncatingRemainder(dividingBy: 360))
        return min(d, 360 - d)
    }

    static func isHit(pointer: Double, notch: Double, level: Int) -> Bool {
        distance(pointer, notch) <= tolerance(level: level)
    }

    /// The next notch lands at least 90 degrees from the pointer.
    static func nextNotch(after pointer: Double, using rng: inout some RandomNumberGenerator) -> Double {
        let offset = Double.random(in: 90...270, using: &rng)
        return (pointer + offset).truncatingRemainder(dividingBy: 360)
    }
}

// MARK: - Combination

enum CombinationRules {
    /// Positions on the dial the sequence uses.
    static let positions = 6
    static let startLength = 3

    static func extend(_ seq: [Int], using rng: inout some RandomNumberGenerator) -> [Int] {
        var s = seq
        var next = Int.random(in: 0..<positions, using: &rng)
        if let last = s.last, next == last { next = (next + 1) % positions }
        s.append(next)
        return s
    }

    static func newSequence(using rng: inout some RandomNumberGenerator) -> [Int] {
        var s: [Int] = []
        for _ in 0..<startLength { s = extend(s, using: &rng) }
        return s
    }

    enum Check: Equatable { case keepGoing, complete, wrong }

    static func check(input: [Int], against seq: [Int]) -> Check {
        guard input.count <= seq.count, Array(seq.prefix(input.count)) == input else { return .wrong }
        return input.count == seq.count ? .complete : .keepGoing
    }
}

// MARK: - Ledger

enum LedgerRules {
    struct Problem: Equatable {
        var text: String
        var answer: Int
        var options: [Int]
    }

    /// Harder operations unlock as the run goes on.
    static func problem(level: Int, using rng: inout some RandomNumberGenerator) -> Problem {
        let op = level < 3 ? Int.random(in: 0...1, using: &rng) : Int.random(in: 0...2, using: &rng)
        let text: String, answer: Int
        switch op {
        case 0:
            let a = Int.random(in: 6...(29 + level * 10), using: &rng)
            let b = Int.random(in: 6...(29 + level * 10), using: &rng)
            text = "\(a) + \(b)"; answer = a + b
        case 1:
            let a = Int.random(in: 20...(49 + level * 10), using: &rng)
            let b = Int.random(in: 3...(a - 1), using: &rng)
            text = "\(a) − \(b)"; answer = a - b
        default:
            let a = Int.random(in: 3...12, using: &rng)
            let b = Int.random(in: 3...(9 + min(level, 6)), using: &rng)
            text = "\(a) × \(b)"; answer = a * b
        }
        return Problem(text: text, answer: answer, options: options(for: answer, using: &rng))
    }

    /// The answer plus three near misses, distinct and positive, shuffled.
    static func options(for answer: Int, using rng: inout some RandomNumberGenerator) -> [Int] {
        var set: Set<Int> = [answer]
        let deltas = [1, 2, 10, -1, -2, -10, 3, -3, 11, -9]
        for d in deltas.shuffled(using: &rng) where set.count < 4 {
            let v = answer + d
            if v > 0 { set.insert(v) }
        }
        var n = 4
        while set.count < 4 { set.insert(answer + n); n += 1 }
        return Array(set).shuffled(using: &rng)
    }
}

// MARK: - Score

enum BreakScore {
    /// One line for the result card.
    static func summary(kind: GameKind, score: Int) -> String {
        switch kind {
        case .rapidFire: return score == 1 ? "1 card known" : "\(score) cards known"
        case .trueFalse: return "\(score) points"
        case .match: return score == 1 ? "1 pair matched" : "\(score) pairs matched"
        case .lockPick: return score == 1 ? "1 lock picked" : "\(score) locks picked"
        case .combination: return "Longest run: \(score)"
        case .ledger: return score == 1 ? "1 sum right" : "\(score) sums right"
        }
    }
}
