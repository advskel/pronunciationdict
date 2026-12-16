/// The parts of one VOA detail page that the importer reads (D-177).
internal struct VOAPage: Equatable {
    /// The name, as VOA writes it.
    internal let name: String

    /// The respelling, with single spaces between words.
    internal let respelling: String

    /// The region, or empty when the page gives none.
    internal let region: String
}
