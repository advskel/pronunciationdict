import PronounceStore

/// The queries the time budgets are measured with, drawn from the dictionary's own keys, for the
/// Mac's benchmark and the phone's Timing check alike (P-DEV-3, P-DEV-4, REQ-UI-32, D-369).
public enum TimingQueries {
    /// A group of suggestion searches, timed and reported together.
    public struct Group: Sendable, Equatable {
        /// The group's name in the report, such as "prefix".
        public let name: String

        /// The texts searched, in order.
        public let queries: [String]
    }

    /// The group of long names the dictionary lacks, typed letter by letter (D-276).
    public static let missingGroup = "long names the dictionary lacks"

    /// The shortest and longest prefix timed.
    public static let prefixLengths = 2...8

    /// The lowest popularity of a key whose prefixes, typos, and lookup are timed.
    private static let popular = 150

    /// Every how many popular keys one is taken.
    private static let stride = 7

    /// The lowest popularity of a long key that a missing name is made from.
    private static let common = 100

    /// The fewest letters of such a long key.
    private static let longKey = 10

    /// Every how many long keys one is taken.
    private static let longStride = 3

    /// What a length is divided by for its half or its middle.
    private static let halves = 2

    /// The suggestion searches, in their groups: prefixes, typos, two words, and long names the
    /// dictionary lacks, typed letter by letter (P-DEV-3, D-276).
    ///
    /// - Parameter rows: The dictionary's keys, in key order.
    /// - Returns: The groups, in that order.
    public static func groups(_ rows: [SearchKeyRow]) -> [Group] {
        let chosen = chosenKeys(rows)
        let prefixes = chosen.flatMap { key in
            prefixLengths.compactMap { $0 <= key.count ? String(key.prefix($0)) : nil }
        }
        let typos = chosen.flatMap(typos(of:))
        let words = rows.filter { $0.display.contains(" ") }
            .enumerated()
            .filter { $0.offset.isMultiple(of: stride * stride) }
            .compactMap { row -> String? in
                let parts = row.element.display.split(separator: " ")
                guard parts.count > 1, let initial = parts[1].first else {
                    return nil
                }
                return "\(parts[0]) \(initial)"
            }
        let missing = missingNames(rows).flatMap(keystrokes(of:))
        return [
            Group(name: "prefix", queries: prefixes),
            Group(name: "typo", queries: typos),
            Group(name: "two words", queries: words),
            Group(name: missingGroup, queries: missing),
        ]
    }

    /// The exact lookups timed: the popular keys the searches start from, each looked up whole
    /// (P-DEV-4, D-369).
    ///
    /// - Parameter rows: The dictionary's keys, in key order.
    /// - Returns: The texts to look up.
    public static func lookups(_ rows: [SearchKeyRow]) -> [String] {
        chosenKeys(rows)
    }

    /// Long names the dictionary lacks (D-276, R3-35): each is the first half of one long,
    /// common key and the second half of another, so it reads like a name, is no key, and has
    /// few keys near it, the typo walk's dearest case.
    ///
    /// - Parameter rows: The dictionary's keys.
    /// - Returns: The names, none of them a key.
    public static func missingNames(_ rows: [SearchKeyRow]) -> [String] {
        let keys = Set(rows.map(\.key))
        let long = rows.filter { row in
            row.popularity >= common && row.key.count >= longKey
                && row.key.allSatisfy { $0.isASCII && $0.isLetter }
        }
        .enumerated()
        .filter { $0.offset.isMultiple(of: longStride) }
        .map(\.element.key)
        return zip(long, long.dropFirst()).map { first, second in
            String(first.prefix(first.count / halves))
                + String(second.dropFirst(second.count / halves))
        }
        .filter { !keys.contains($0) }
    }

    /// A text as it is typed letter by letter: after each keystroke.
    ///
    /// - Parameter text: The text.
    /// - Returns: Its beginnings, from one letter to the whole.
    public static func keystrokes(of text: String) -> [String] {
        text.indices.map { String(text[...$0]) }
    }

    /// Every seventh popular key longer than the shortest prefix.
    ///
    /// - Parameter rows: The dictionary's keys.
    /// - Returns: The keys.
    private static func chosenKeys(_ rows: [SearchKeyRow]) -> [String] {
        rows.filter { row in
            row.popularity >= popular && row.key.count > prefixLengths.lowerBound
        }
        .enumerated()
        .filter { $0.offset.isMultiple(of: stride) }
        .map(\.element.key)
    }

    /// Four typos of a key: its middle letter dropped, doubled, or swapped with the one before,
    /// and its first letter changed to q.
    ///
    /// - Parameter key: The key, longer than two letters.
    /// - Returns: The typos.
    private static func typos(of key: String) -> [String] {
        var letters = Array(key)
        let middle = letters.count / halves
        let dropped = String(letters.enumerated().filter { $0.offset != middle }.map(\.element))
        let doubled = String(letters[...middle]) + String(letters[middle...])
        letters.swapAt(middle - 1, middle)
        let swapped = String(letters)
        let first = "q" + key.dropFirst()
        return [dropped, doubled, swapped, first]
    }
}
