/// What the merge knows about one source of P-SRC: its rank, its family, whether it gives
/// capitals, and its confidence when its family is alone (P-CONF-3).
internal struct SourceProfile: Sendable, Hashable {
    /// Its rank; 1 is highest.
    internal let rank: Int

    /// The family of sources that are not independent of it.
    internal let family: String

    /// Whether the source gives capital letters (REQ-IMP-5).
    internal let isCaseAware: Bool

    /// Its confidence when its family is the only one (P-CONF-3).
    internal let confidence: Double
}
