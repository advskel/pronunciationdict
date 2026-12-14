/// One row of the report's coverage table: a test list and the design notes' figures for it
/// (REQ-OUT-3, D-116).
internal struct TestList: Equatable {
    /// The row's title.
    internal let title: String

    /// The spellings; empty for a list that is missing until the evaluation set brings it (M18).
    internal let items: [String]

    /// Whether the list holds places, which a spelling of several words also covers when each
    /// word does (D-116).
    internal let isPlace: Bool

    /// The design notes' figures (§5 there), as they write them: Misaki only, CMUdict only, and
    /// all five, in percent.
    internal let notes: [String]
}
