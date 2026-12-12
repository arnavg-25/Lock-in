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

    // MARK: - Other sources, converted to `front :: back` lines for review

    /// A file's text: CSV is converted; TSV/TXT (Quizlet and Anki exports
    /// are tab-separated) pass through. Anki's `#` header lines are dropped.
    static func fromFile(_ text: String, isCSV: Bool) -> String {
        let body = isCSV ? fromCSV(text) : text
        return body.components(separatedBy: .newlines)
            .filter { !$0.hasPrefix("#") }
            .joined(separator: "\n")
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// First two columns of each CSV row, honouring quotes ("a, b" and "").
    static func fromCSV(_ text: String) -> String {
        var rows: [[String]] = [], row: [String] = [], field = ""
        var quoted = false
        var chars = Array(text.replacingOccurrences(of: "\r\n", with: "\n")).makeIterator()
        var pending: Character? = nil
        func next() -> Character? {
            if let p = pending { pending = nil; return p }
            return chars.next()
        }
        while let c = next() {
            if quoted {
                if c == "\"" {
                    if let n = next() {
                        if n == "\"" { field.append("\"") } else { quoted = false; pending = n }
                    } else { quoted = false }
                } else { field.append(c) }
            } else {
                switch c {
                case "\"": quoted = true
                case ",": row.append(field); field = ""
                case "\n", "\r": row.append(field); field = ""; rows.append(row); row = []
                default: field.append(c)
                }
            }
        }
        if !field.isEmpty || !row.isEmpty { row.append(field); rows.append(row) }
        return rows.compactMap { r -> String? in
            let cols = r.map { $0.replacingOccurrences(of: "\n", with: " ").trimmingCharacters(in: .whitespaces) }
            guard cols.count >= 2, !cols[0].isEmpty || !cols[1].isEmpty else { return nil }
            return "\(cols[0]) :: \(cols[1])"
        }.joined(separator: "\n")
    }

    /// Text read off a photographed page. A line with a dash or colon becomes
    /// a card; a line without one continues the definition above it (printed
    /// definitions wrap). Everything else is left for the person to fix.
    static func fromScan(lines: [String]) -> String {
        var out: [String] = []
        var lastWasCard = false
        for raw in lines {
            let line = raw.trimmingCharacters(in: .whitespaces)
            guard !line.isEmpty else { lastWasCard = false; continue }
            if let (f, b) = scanSplit(line) {
                out.append("\(f) :: \(b)")
                lastWasCard = true
            } else if lastWasCard, let first = line.first, first.isLowercase || first.isNumber || first == "(" {
                out[out.count - 1] += " " + line
            } else {
                out.append(line)
                lastWasCard = false
            }
        }
        return out.joined(separator: "\n")
    }

    private static func scanSplit(_ line: String) -> (String, String)? {
        if line.contains("::") || line.contains("\t") { return split(line) }
        for sep in [" – ", " — ", " - ", ": "] {
            guard let r = line.range(of: sep) else { continue }
            let f = line[..<r.lowerBound].trimmingCharacters(in: .whitespaces)
            let b = line[r.upperBound...].trimmingCharacters(in: .whitespaces)
            // A term is short; a long left side is a sentence, not a card.
            guard !f.isEmpty, !b.isEmpty, f.count <= 60, f.split(separator: " ").count <= 8 else { continue }
            return (f, b)
        }
        return nil
    }
}

