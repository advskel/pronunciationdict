import PronounceKit

/// How many articles used one infobox, and each kind it gave them with its count, for the report
/// (D-167, R2-35).
internal struct InfoboxTally: Sendable, Hashable {
    /// How many articles each kind was given, among those whose first infobox it was.
    internal private(set) var kinds: [EntryKind: Int] = [:]

    /// The number of articles whose first infobox it was.
    internal var count: Int {
        kinds.values.reduce(0, +)
    }

    /// Every kind the infobox gave, with its count, as the report's cell shows them: the most
    /// given first, then in the order of P-ENT-1, such as "person 1171, organization 119".
    internal var kind: KindCounts {
        let ordered = kinds.sorted { lhs, rhs in
            lhs.value != rhs.value ? lhs.value > rhs.value : lhs.key < rhs.key
        }
        return KindCounts(
            code: ordered.map { "\($0.key.code) \($0.value)" }.joined(separator: ", "))
    }

    /// Counts one more article given a kind.
    ///
    /// - Parameter kind: The kind the article was given.
    internal mutating func add(_ kind: EntryKind) {
        kinds[kind, default: 0] += 1
    }
}
