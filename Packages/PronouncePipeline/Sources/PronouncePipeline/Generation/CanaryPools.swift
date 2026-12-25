import PronounceKit

/// The entries a chunk's canaries are picked from (REQ-GEN-2, D-319).
internal struct CanaryPools: Sendable {
    /// The canaries of the list's kinds.
    internal let all: [Canary]

    /// Those of the kinds the list wants first, if it names any (D-423).
    internal let first: [Canary]

    /// How many to take from `first`, when it has as many.
    internal let firstCount: Int

    /// The pools of a chunk's list: for the headwords, as many names first as the share of names
    /// among its lines (D-446), and for the others P-GEN-10.
    ///
    /// - Parameters:
    ///   - list: The list.
    ///   - lines: The chunk's lines.
    ///   - canaries: The canaries of each kind.
    ///   - headwords: The headwords, which say which lines are names.
    ///   - names: The search keys of the names that may be canaries of `world-names` (D-477).
    internal init(
        list: GapList,
        lines: [GapLine],
        canaries: [EntryKind: [Canary]],
        headwords: HeadwordList,
        names: Set<String>
    ) {
        self.init(
            all: list.canaryKinds.flatMap { canaries[$0] ?? [] }.filter { canary in
                list != .worldNames || names.contains(canary.line.match.key)
            },
            first: list.firstCanaryKinds.flatMap { canaries[$0] ?? [] },
            firstCount: list == .headwords
                ? headwords.nameCanaries(among: lines) : PipelineConstants.fewestFirstCanaries
        )
    }

    /// Makes the pools.
    ///
    /// - Parameters:
    ///   - all: The canaries of the list's kinds.
    ///   - first: Those of the kinds the list wants first.
    ///   - firstCount: How many to take from `first`.
    internal init(all: [Canary], first: [Canary], firstCount: Int) {
        self.all = all
        self.first = first
        self.firstCount = firstCount
    }
}
