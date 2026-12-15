/// A bold term of a lead, `'''Peabody'''`, as written, with where it ends (`05` §3).
internal struct BoldTerm: Sendable, Hashable {
    /// The text between the bold marks, as written.
    internal let text: String

    /// Where it ends in the lead, in characters, after its closing marks.
    internal let end: Int
}
