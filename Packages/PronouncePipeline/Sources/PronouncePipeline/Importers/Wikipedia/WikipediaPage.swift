/// One page of a response: its title, its lead's wikitext, and its page properties (D-155).
internal struct WikipediaPage: Decodable {
    /// The keys of a page in a response.
    private enum CodingKeys: String, CodingKey {
        /// The article's title.
        case title = "title"

        /// The page's latest revision.
        case revisions = "revisions"

        /// The page properties.
        case pageProperties = "pageprops"
    }

    /// The page property of a disambiguation page.
    private static let disambiguationProperty = "disambiguation"

    /// The page property of the local short description, which `05` §3 makes the detail.
    private static let shortDescriptionProperty = "wikibase-shortdesc"

    /// The article's title.
    internal let title: String

    /// The page's latest revision, empty for a missing page.
    internal let revisions: [WikipediaRevision]

    /// The page properties asked for, empty when the page has none.
    internal let pageprops: [String: String]

    /// The lead's wikitext, empty when the page has none.
    internal var lead: String {
        revisions.first?.slots["main"]?.content ?? ""
    }

    /// Whether the page is a disambiguation page, which is skipped (D-167).
    internal var isDisambiguation: Bool {
        pageprops[Self.disambiguationProperty] != nil
    }

    /// The short description, if the page has one.
    internal var shortDescription: String? {
        pageprops[Self.shortDescriptionProperty]
    }

    /// Reads a page, taking an absent revision list or property map as empty.
    ///
    /// - Parameter decoder: The decoder.
    /// - Throws: `DecodingError` when the page does not have the shape of a response's page.
    internal init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        title = try container.decode(String.self, forKey: .title)
        revisions =
            try container.decodeIfPresent([WikipediaRevision].self, forKey: .revisions) ?? []
        pageprops =
            try container.decodeIfPresent([String: String].self, forKey: .pageProperties) ?? [:]
    }
}
