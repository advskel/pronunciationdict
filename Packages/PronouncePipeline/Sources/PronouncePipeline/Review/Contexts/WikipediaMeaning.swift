/// One line of a page of several meanings (REQ-REV-8).
internal struct WikipediaMeaning: Hashable, Sendable {
    /// What the line says.
    internal let text: String

    /// The title of the article it names; nil when it links to none.
    internal let title: String?
}
