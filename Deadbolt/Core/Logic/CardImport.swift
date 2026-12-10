import Foundation

/// Bulk import: one card per line, `term :: definition`. A tab also works,
/// so a two-column copy from a spreadsheet pastes straight in. Pure, tested.
enum CardImport {
    struct Parsed: Equatable {
        var front: String
        var back: String
    }

    struct Result: Equatable {
        var cards: [Parsed] = []
        /// Lines that had text but no separator, with 1-based line numbers.
        var rejected: [(line: Int, text: String)] = []
        /// Fronts skipped because the deck (or the paste) already has them.
        var duplicates: [String] = []

        static func == (a: Result, b: Result) -> Bool {
            a.cards == b.cards && a.duplicates == b.duplicates
                && a.rejected.map(\.line) == b.rejected.map(\.line)
                && a.rejected.map(\.text) == b.rejected.map(\.text)
        }
    }

    static let maxLength = 200

    static func parse(_ text: String, existingFronts: [String] = []) -> Result {
        var result = Result()
        var seen = Set(existingFronts.map(key))
        for (i, raw) in text.components(separatedBy: .newlines).enumerated() {
            let line = raw.trimmingCharacters(in: .whitespaces)
            guard !line.isEmpty else { continue }
            guard let (f, b) = split(line) else {
                result.rejected.append((i + 1, line))
                continue
            }
            let front = String(f.prefix(maxLength)), back = String(b.prefix(maxLength))
            guard !front.isEmpty, !back.isEmpty else {
                result.rejected.append((i + 1, line))
                continue
            }
            if seen.contains(key(front)) {
                result.duplicates.append(front)
                continue
            }
            seen.insert(key(front))
            result.cards.append(Parsed(front: front, back: back))
        }
        return result
    }

    private static func split(_ line: String) -> (String, String)? {
        for sep in ["::", "\t"] {
            if let r = line.range(of: sep) {
                let f = line[..<r.lowerBound].trimmingCharacters(in: .whitespaces)
                let b = line[r.upperBound...].trimmingCharacters(in: .whitespaces)
                return (f, b)
            }
        }
        return nil
    }

    private static func key(_ s: String) -> String {
        s.trimmingCharacters(in: .whitespaces).lowercased()
    }
}
