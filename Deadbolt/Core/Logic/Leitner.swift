import Foundation

/// Leitner boxes: every card sits in box 1 (new / missed) to 5 (known).
/// A hit moves it up one box, a miss sends it back to box 1, and lower boxes
/// are drawn far more often. Pure, unit-tested.
enum Leitner {
    static let boxes = 1...5

    static func promote(_ box: Int) -> Int { min(boxes.upperBound, max(boxes.lowerBound, box) + 1) }
    static func demote(_ box: Int) -> Int { boxes.lowerBound }

    /// Draw weight per box: box 1 is 16x as likely as box 5.
    static func weight(box: Int) -> Int {
        let b = min(boxes.upperBound, max(boxes.lowerBound, box))
        return 1 << (boxes.upperBound - b)
    }

    /// Pick up to `count` distinct ids, weighted by box, without replacement.
    static func pick<ID: Hashable>(_ count: Int, from cards: [(id: ID, box: Int)],
                                   using rng: inout some RandomNumberGenerator) -> [ID] {
        var pool = cards
        var out: [ID] = []
        while out.count < count, !pool.isEmpty {
            let total = pool.reduce(0) { $0 + weight(box: $1.box) }
            var roll = Int.random(in: 0..<total, using: &rng)
            var index = 0
            for (i, c) in pool.enumerated() {
                roll -= weight(box: c.box)
                if roll < 0 { index = i; break }
            }
            out.append(pool.remove(at: index).id)
        }
        return out
    }

    /// Short names for the five boxes, as the catalog shows them.
    static func name(box: Int) -> String {
        switch box {
        case ...1: "New"
        case 2: "Shaky"
        case 3: "Okay"
        case 4: "Good"
        default: "Known"
        }
    }
}

/// A deterministic generator so games and tests can replay a round.
struct SeededRNG: RandomNumberGenerator {
    private var state: UInt64
    init(seed: UInt64) { state = seed &+ 0x9E37_79B9_7F4A_7C15 }

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}
