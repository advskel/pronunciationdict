/// A search key that starts with a query, with what ranks it among the others (REQ-SRCH-2).
///
/// The keys in memory and those read from the dictionary (D-404) are ranked together as this
/// type orders them: by popularity, then length, then code points.
public struct PrefixKey: Sendable, Hashable, Comparable {
    /// The key.
    public let key: String

    /// Its popularity (P-SRCH-7).
    public let popularity: Int

    /// The text a suggestion shows for it (REQ-IDX-4).
    public let text: String

    /// Makes a key.
    ///
    /// - Parameters:
    ///   - key: The key.
    ///   - popularity: Its popularity.
    ///   - text: The text shown for it.
    public init(key: String, popularity: Int, text: String) {
        self.key = key
        self.popularity = popularity
        self.text = text
    }

    /// The texts of the best of some keys, each text once (REQ-SRCH-2, D-237).
    ///
    /// - Parameters:
    ///   - keys: The keys, in any order.
    ///   - count: The most texts to give.
    /// - Returns: The texts, best first.
    public static func texts(of keys: [Self], count: Int) -> [String] {
        var best: [String] = []
        for candidate in keys.sorted()
        where best.count < count && !best.contains(candidate.text) {
            best.append(candidate.text)
        }
        return best
    }

    /// Whether one key ranks before another: the more popular, then the shorter, then the first
    /// in code-point order.
    ///
    /// - Parameters:
    ///   - lhs: One key.
    ///   - rhs: Another.
    /// - Returns: True when `lhs` ranks first.
    public static func < (lhs: Self, rhs: Self) -> Bool {
        if lhs.popularity != rhs.popularity {
            return lhs.popularity > rhs.popularity
        }
        let lengths = (lhs.key.unicodeScalars.count, rhs.key.unicodeScalars.count)
        return lengths.0 != lengths.1
            ? lengths.0 < lengths.1
            : lhs.key.unicodeScalars.lexicographicallyPrecedes(rhs.key.unicodeScalars)
    }
}
