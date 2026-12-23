import PronounceKit

/// A word that both references have and we show (REQ-EVAL-7).
internal struct SharedWord: Sendable {
    /// The first reference's rows of the word.
    internal let first: [ComparedRow]

    /// The second's.
    internal let second: [ComparedRow]

    /// The word's popularity.
    internal var popularity: Int { first.first?.popularity ?? 0 }

    /// Whether some sound of one reference is some sound of the other.
    internal var isAgreed: Bool {
        let others = second.flatMap(\.sounds)
        return first.flatMap(\.sounds).contains { sound in
            others.contains { sound.isSameSound(as: $0) }
        }
    }

    /// Whether every sound of both references is other than our first.
    internal var bothDifferFromFirst: Bool { (first + second).allSatisfy { $0.first != .same } }

    /// Whether every sound of both references is other than every sound we show.
    internal var bothDifferFromAll: Bool { (first + second).allSatisfy { $0.nearest != .same } }

    /// Whether our first sound is one of each reference's.
    internal var bothHaveFirst: Bool {
        first.contains { $0.first == .same } && second.contains { $0.first == .same }
    }

    /// The word's line in the file of words both references say otherwise, in the private folder.
    internal var line: String {
        let texts = { (rows: [ComparedRow]) in
            var seen: [String] = []
            for sound in rows.flatMap(\.sounds).map(\.text) where !seen.contains(sound) {
                seen.append(sound)
            }
            return seen.joined(separator: ", ")
        }
        return [
            first.first?.spelling ?? "", String(popularity),
            first.first?.shown.joined(separator: ", ") ?? "", texts(first), texts(second),
            isAgreed ? "yes" : "no",
        ]
        .joined(separator: "\t")
    }

    /// The words both references have, the most popular first, then by key.
    ///
    /// A row about one person or place is not counted: the other reference may mean another.
    ///
    /// - Parameters:
    ///   - first: The first reference's measured rows.
    ///   - second: The second's.
    /// - Returns: The words.
    internal static func all(first: [ComparedRow], second: [ComparedRow]) -> [Self] {
        let others = Dictionary(grouping: second.filter(\.isWhole), by: \.key)
        return Dictionary(grouping: first.filter(\.isWhole), by: \.key)
            .compactMap { key, rows in others[key].map { (key, Self(first: rows, second: $0)) } }
            .sorted { one, other in
                one.1.popularity == other.1.popularity
                    ? one.0.precedesInCodePoints(other.0)
                    : one.1.popularity > other.1.popularity
            }
            .map(\.1)
    }
}
