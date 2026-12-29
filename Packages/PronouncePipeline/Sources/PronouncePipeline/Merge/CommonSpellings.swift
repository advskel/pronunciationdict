import PronounceKit

/// How the word frequency list spells the words that have an accent somewhere (REQ-MRG-8, D-455,
/// D-508, D-512).
internal struct CommonSpellings: Sendable {
    /// Knows no spelling, so that every name keeps its accents.
    internal static let empty = Self(words: [], rarities: [])

    /// The most frequent words (P-MRG-3), in small letters.
    private let frequent: Set<String>

    /// Every word of the list with an accent, in small letters, by its letters without it, the most
    /// frequent first.
    private let accented: [String: [String]]

    /// How rare each word is, in centibels, in small letters.
    private let rarities: [String: Int]

    /// Reads the list.
    ///
    /// - Parameters:
    ///   - words: Its words, the most frequent first.
    ///   - rarities: How rare each is, in centibels; none for a list that only orders its words.
    internal init(words: [String], rarities: [Int]) {
        frequent = Set(
            words.prefix(PipelineConstants.commonSpellingsConsidered).map { $0.lowercased() })
        var byLetters: [String: [String]] = [:]
        for word in words {
            let plain = SpellingKeys.withoutAccents(word)
            if plain != word {
                byLetters[plain.lowercased(), default: []].append(word.lowercased())
            }
        }
        accented = byLetters
        self.rarities = Dictionary(
            zip(words.map { $0.lowercased() }, rarities), uniquingKeysWith: min)
    }

    /// A name without its accents, when the list has it so among its most frequent words and
    /// nowhere with them: *Cháng* is written *Chang*, while *José* and *Beyoncé* keep theirs.
    ///
    /// - Parameter name: The name, with its capitals.
    /// - Returns: The plain spelling, or nil when the name keeps its own.
    internal func plainForm(of name: String) -> String? {
        let plain = SpellingKeys.withoutAccents(name)
        let letters = plain.lowercased()
        guard plain != name, frequent.contains(letters),
            accented[letters]?.contains(name.lowercased()) != true
        else {
            return nil
        }
        return plain
    }

    /// The accented spellings of some letters that the list has, the most frequent first.
    ///
    /// - Parameter plain: The letters, without an accent.
    /// - Returns: The spellings, in small letters.
    internal func accentedForms(of plain: String) -> [String] {
        accented[plain.lowercased()] ?? []
    }

    /// Whether English text writes one spelling often enough beside another: the list has it, and
    /// the other is not in it or at most so much more frequent (D-508).
    ///
    /// - Parameters:
    ///   - spelling: The spelling.
    ///   - other: The other one.
    ///   - margin: How much rarer it may be, in centibels.
    /// - Returns: False for a spelling that the list lacks.
    internal func has(_ spelling: String, beside other: String, within margin: Int) -> Bool {
        guard let own = rarities[spelling.lowercased()] else {
            return false
        }
        return rarities[other.lowercased()].map { own - $0 <= margin } ?? true
    }

    /// Whether the list has a spelling.
    ///
    /// - Parameter spelling: The spelling.
    /// - Returns: True when it has.
    internal func has(_ spelling: String) -> Bool { rarities[spelling.lowercased()] != nil }
}
