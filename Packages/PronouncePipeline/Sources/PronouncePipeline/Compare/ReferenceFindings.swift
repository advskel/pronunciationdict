/// What `compare` found, for its report (REQ-EVAL-7).
internal struct ReferenceFindings: Sendable {
    /// The dictionary's data version.
    internal let dataVersion: String

    /// What became of each reference's rows.
    internal let outcomes: [ReferencePlace: [RowOutcome]]

    /// The headwords the dictionary lacks.
    internal let headwords: HeadwordCounts

    /// The words both references have, most popular first.
    internal let shared: [SharedWord]

    /// Keeps what was found.
    ///
    /// - Parameters:
    ///   - dataVersion: The dictionary's data version.
    ///   - outcomes: What became of each reference's rows.
    ///   - headwords: The headwords the dictionary lacks.
    internal init(
        dataVersion: String,
        outcomes: [ReferencePlace: [RowOutcome]],
        headwords: HeadwordCounts
    ) {
        self.dataVersion = dataVersion
        self.outcomes = outcomes
        self.headwords = headwords
        shared = SharedWord.all(
            first: Self.compared(outcomes[.first] ?? []),
            second: Self.compared(outcomes[.second] ?? []))
    }

    /// The measured rows of a reference.
    ///
    /// - Parameter outcomes: What became of its rows.
    /// - Returns: The measured ones.
    internal static func compared(_ outcomes: [RowOutcome]) -> [ComparedRow] {
        outcomes.compactMap { outcome in
            if case .compared(let row) = outcome { row } else { nil }
        }
    }
}
