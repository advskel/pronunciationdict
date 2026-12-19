/// One published source an item was checked against (D-287).
internal struct EvaluationSource: Sendable, Hashable {
    /// The source's name, such as "Merriam-Webster".
    internal let name: String

    /// The page's link.
    internal let link: String

    /// What the source says, in its own notation.
    internal let says: String

    /// The date the agent checked it, as YYYY-MM-DD.
    internal let checked: String
}
