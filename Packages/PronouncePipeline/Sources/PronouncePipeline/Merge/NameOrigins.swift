import PronounceFlow
import PronounceKit

/// What the English Wiktionary says of where a name comes from, which decides the native forms the
/// name may have (D-475).
///
/// *Nguyen* is "a surname from Vietnamese" there, so its Vietnamese form is its native one and its
/// Czech one is not; *Martin* names no living language, so none of the ten that have a *Martin* is.
internal struct NameOrigins: Sendable, Equatable {
    /// Origins of no name, which let every form through.
    internal static let unknown = Self()

    /// The words that make another language of the name after them: "Old French" is not French.
    private static let otherStages: Set<Substring> = [
        "ancient", "classical", "early", "late", "low", "middle", "old", "primitive", "proto",
        "vulgar",
    ]

    /// Further names a language goes by in Wiktionary's text, under the code that stands for it.
    private static let otherNames: [String: [String]] = [
        "fa": ["Farsi"], "nb": ["Norwegian"], "nn": ["Norwegian"],
        "sh": ["Bosnian", "Croatian", "Montenegrin", "Serbian"], "tl": ["Filipino"],
        "zh": ["Cantonese", "Mandarin"],
    ]

    /// The glosses and etymologies of the English entries, by search key.
    private var texts: [String: String] = [:]

    /// The etymologies of the English entries of other proper nouns, by search key, which say only
    /// what comes first: *Paz* has an entry for the river alone, "borrowed from Spanish" (D-482).
    private var otherTexts: [String: String] = [:]

    /// The words of a text in small letters; a hyphen joins two into one, so that
    /// "Proto-Germanic" and "Sino-Vietnamese" name no living language.
    ///
    /// - Parameter text: The text.
    /// - Returns: The words.
    private static func words(of text: String) -> [Substring] {
        text.lowercased().split { !$0.isLetter && $0 != "-" }
    }

    /// Whether a text names a language, and not an earlier stage of it.
    ///
    /// - Parameters:
    ///   - language: The language.
    ///   - text: The text.
    /// - Returns: True when it does.
    private static func isNamed(_ language: LanguageTag, in text: String) -> Bool {
        let words = Self.words(of: text)
        let main = language.languageSubtag
        let names =
            [LanguageNames.knownName(of: language)].compactMap(\.self)
            + (Self.otherNames[main] ?? [])
        return names.contains { name in
            let wanted = Self.words(of: name)
            return words.indices.contains { start in
                words[start...].starts(with: wanted)
                    && (start == 0 || !Self.otherStages.contains(words[start - 1]))
            }
        }
    }

    /// Takes in what an English entry says of a name.
    ///
    /// - Parameters:
    ///   - text: Its glosses and its etymology.
    ///   - spelling: The name.
    internal mutating func add(_ text: String, of spelling: String) {
        texts[SpellingKeys.searchKey(spelling), default: ""] += text + "\n"
    }

    /// Takes in what the English entry of a proper noun that is no personal name says of it.
    ///
    /// - Parameters:
    ///   - etymology: Its etymology.
    ///   - spelling: The proper noun.
    internal mutating func addOther(_ etymology: String, of spelling: String) {
        otherTexts[SpellingKeys.searchKey(spelling), default: ""] += etymology + "\n"
    }

    /// Whether an English entry of the spelling says that it comes from a language, whose form is
    /// then before the others (D-482).
    ///
    /// - Parameters:
    ///   - language: The language.
    ///   - key: The spelling's search key.
    /// - Returns: False too for a spelling without an English entry.
    internal func name(_ language: LanguageTag, forKey key: String) -> Bool {
        [texts[key], otherTexts[key]].compactMap(\.self).contains { Self.isNamed(language, in: $0) }
    }

    /// Whether a form of one language may be a name's native form: the English Wiktionary has no
    /// entry for the name, or one that names the language (D-475).
    ///
    /// - Parameters:
    ///   - language: The form's language.
    ///   - key: The name's search key.
    /// - Returns: True when it may.
    internal func allow(_ language: LanguageTag, forKey key: String) -> Bool {
        texts[key].map { Self.isNamed(language, in: $0) } ?? true
    }
}
