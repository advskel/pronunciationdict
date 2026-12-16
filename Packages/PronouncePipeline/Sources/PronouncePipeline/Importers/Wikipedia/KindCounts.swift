/// The kinds one infobox gave, each with its count, as one cell of the report's table (D-167,
/// R2-35).
internal struct KindCounts: Sendable, Hashable {
    /// The cell's text, such as "person 1171, organization 119".
    internal let code: String
}
