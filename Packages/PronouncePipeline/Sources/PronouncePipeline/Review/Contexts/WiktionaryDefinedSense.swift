import Foundation

/// One sense of a line of the kaikki.org extract, of which the definition is read, and the word it
/// is a form of (REQ-REV-8).
internal struct WiktionaryDefinedSense: Decodable, Sendable {
    /// Another word a sense names.
    private struct Target: Decodable {
        /// The word.
        let word: String?
    }

    /// The keys read.
    private enum CodingKeys: String, CodingKey {
        /// The words it is another form of.
        case altOf = "alt_of"

        /// The words it is an inflected form of.
        case formOf = "form_of"

        /// The definition, after the headings it stands under.
        case glosses = "glosses"

        /// Its tags.
        case tags = "tags"
    }

    /// How a sense begins that only names another word for the same thing.
    private static let synonym = "Synonym of "

    /// The characters that may follow that word.
    private static let synonymEnds: Set<Character> = [".", ",", ";", ":", "("]

    /// The tags of a sense no longer used, which comes after the others.
    private static let oldTags: Set<String> = ["archaic", "obsolete"]

    /// The definition, empty when the sense has none.
    internal let gloss: String

    /// The word this one is a form of, if the sense says no more than that.
    internal let base: String?

    /// Whether the sense is no longer used.
    internal let isOld: Bool

    /// Decodes a sense.
    ///
    /// - Parameter decoder: The decoder.
    /// - Throws: `DecodingError` when a field has the wrong shape.
    internal init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        // The last is the sense's own; those before it are the headings it stands under.
        gloss = try container.decodeIfPresent([String].self, forKey: .glosses)?.last ?? ""
        let targets =
            (try container.decodeIfPresent([Target].self, forKey: .altOf) ?? [])
            + (try container.decodeIfPresent([Target].self, forKey: .formOf) ?? [])
        base = targets.compactMap(\.word).first ?? Self.synonym(in: gloss)
        let tags = try container.decodeIfPresent([String].self, forKey: .tags) ?? []
        isOld = !Self.oldTags.isDisjoint(with: tags)
    }
    /// The word a sense gives as another name of the same thing, as in "Synonym of Marcionism.".
    ///
    /// - Parameter gloss: The definition.
    /// - Returns: The word, or nil for a definition of another form.
    private static func synonym(in gloss: String) -> String? {
        guard gloss.hasPrefix(synonym) else {
            return nil
        }
        let word = gloss.dropFirst(synonym.count).prefix { !synonymEnds.contains($0) }
        return word.isEmpty ? nil : word.trimmingCharacters(in: .whitespaces)
    }
}
