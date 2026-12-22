/// What Wikidata says of one brand or business (REQ-CAT-1, D-399).
internal struct BrandFact: Hashable, Sendable {
    /// Its name, cleaned as `BrandList` cleans it.
    internal let name: String

    /// Its kind and its description.
    internal let category: ListCategory
}
