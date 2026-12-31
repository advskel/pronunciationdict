/// One line of the kaikki.org extract: a word of one language, part of speech, and etymology.
///
/// Only the fields the importer reads are decoded; the others are ignored (D-139).
internal struct WiktionaryEntry: Decodable, Sendable {
    /// The keys read from a line.
    private enum CodingKeys: String, CodingKey {
        /// The headword.
        case word = "word"

        /// The part of speech.
        case pos = "pos"

        /// The language's Wiktionary code.
        case langCode = "lang_code"

        /// The etymology's number, absent when the word has one etymology.
        case etymologyNumber = "etymology_number"

        /// The pronunciations and other sounds.
        case sounds = "sounds"

        /// The etymology's text.
        case etymologyText = "etymology_text"

        /// The etymology's templates.
        case etymologyTemplates = "etymology_templates"

        /// The senses.
        case senses = "senses"

        /// The inflected and other forms.
        case forms = "forms"

        /// The page's title, where it is not the headword.
        case originalTitle = "original_title"
    }

    /// How the title of a page begins that holds a word nobody wrote down, which its descendants
    /// let one work out.
    private static let reconstruction = "Reconstruction:"

    /// The headword as Wiktionary spells it.
    internal let word: String

    /// The part of speech, such as `noun` or `name`.
    internal let pos: String?

    /// The language's Wiktionary code, such as `en` or `it`.
    internal let langCode: String?

    /// The etymology's number, nil when the word has one etymology.
    internal let etymologyNumber: Int?

    /// The sounds; those with an `ipa` are pronunciations.
    internal let sounds: [WiktionarySound]

    /// The etymology's templates, in order.
    internal let etymologyTemplates: [WiktionaryTemplate]

    /// The etymology as text, or no text.
    internal let etymology: String

    /// The categories of every sense.
    internal let senseCategories: [String]

    /// The glosses of every sense.
    internal let glosses: [String]

    /// Whether every sense is only a form or another way to write another word.
    internal let isOnlyForm: Bool

    /// Whether every sense is only a misspelling of another word (REQ-MRG-17).
    internal let isOnlyMisspelling: Bool

    /// The first word that a sense is another way to write, if one names it.
    internal let meant: String?

    /// The forms Wiktionary tags as romanizations.
    internal let romanizations: [String]

    /// Whether Wiktionary only reconstructs the word, such as the Proto-Germanic *Agiþewaz*.
    internal let isReconstructed: Bool

    /// Decodes the fields the importer reads.
    ///
    /// - Parameter decoder: The decoder.
    /// - Throws: `DecodingError` when the word is missing or a field has the wrong shape.
    internal init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        word = try container.decode(String.self, forKey: .word)
        pos = try container.decodeIfPresent(String.self, forKey: .pos)
        langCode = try container.decodeIfPresent(String.self, forKey: .langCode)
        etymologyNumber = try container.decodeIfPresent(
            WiktionaryNumber.self, forKey: .etymologyNumber)?.value
        sounds = try container.decodeIfPresent([WiktionarySound].self, forKey: .sounds) ?? []
        etymologyTemplates =
            try container.decodeIfPresent([WiktionaryTemplate].self, forKey: .etymologyTemplates)
            ?? []
        let senses = try container.decodeIfPresent([WiktionarySense].self, forKey: .senses) ?? []
        senseCategories = senses.flatMap(\.categories)
        glosses = senses.flatMap(\.glosses)
        isOnlyForm = !senses.isEmpty && senses.allSatisfy(\.isForm)
        isOnlyMisspelling = !senses.isEmpty && senses.allSatisfy(\.isMisspelling)
        meant = senses.lazy.compactMap(\.meant).first
        etymology = try container.decodeIfPresent(String.self, forKey: .etymologyText) ?? ""
        let forms = try container.decodeIfPresent([WiktionaryForm].self, forKey: .forms) ?? []
        romanizations = forms.filter { $0.tags.contains(WiktionaryTags.romanization) }.map(\.form)
        let title = try container.decodeIfPresent(String.self, forKey: .originalTitle)
        isReconstructed = title?.hasPrefix(Self.reconstruction) == true
    }
}
