/// One sense of a Wiktionary entry, of which the categories and the glosses are read.
internal struct WiktionarySense: Decodable, Sendable {
    /// The sense's categories, such as "English surnames".
    internal let categories: [String]

    /// The sense's glosses, such as "A surname from Vietnamese".
    internal let glosses: [String]

    /// Whether the sense is only a form or another way to write another word.
    internal let isForm: Bool

    /// Whether the sense is only a misspelling of another word (REQ-MRG-17).
    internal let isMisspelling: Bool

    /// The first word that the sense is another way to write, if it names one.
    internal let meant: String?

    /// Decodes the categories and the glosses, skipping any that is not text.
    ///
    /// - Parameter decoder: The decoder.
    /// - Throws: `DecodingError` when the field has the wrong shape.
    internal init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: WiktionaryKey.self)
        categories =
            try container.decodeIfPresent([LossyText].self, forKey: .categories)?
            .compactMap(\.text) ?? []
        glosses =
            try container.decodeIfPresent([LossyText].self, forKey: .glosses)?
            .compactMap(\.text) ?? []
        isForm = container.contains(.formOf) || container.contains(.altOf)
        isMisspelling =
            try container.decodeIfPresent([LossyText].self, forKey: .tags)?
            .contains { $0.text == WiktionaryTags.misspelling } == true
        meant = try container.decodeIfPresent([WiktionaryMeant].self, forKey: .altOf)?.first?.word
    }
}
