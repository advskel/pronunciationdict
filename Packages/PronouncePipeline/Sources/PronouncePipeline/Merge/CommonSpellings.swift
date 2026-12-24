import PronounceKit

/// How the word frequency list spells the words that have an accent somewhere (REQ-MRG-8, D-455).
internal struct CommonSpellings: Sendable {
    /// Knows no spelling, so that every name keeps its accents.
    internal static let empty = Self(words: [])

    /// The most frequent words (P-MRG-3), in small letters.
    private let frequent: Set<String>

    /// Every word of the list with an accent, in small letters.
    private let accented: Set<String>

    /// Reads the list.
    ///
    /// - Parameter words: Its words, the most frequent first.
    internal init(words: [String]) {
        frequent = Set(
            words.prefix(PipelineConstants.commonSpellingsConsidered).map { $0.lowercased() })
        accented = Set(
            words.filter { SpellingKeys.withoutAccents($0) != $0 }.map { $0.lowercased() })
    }

    /// A name without its accents, when the list has it so among its most frequent words and
    /// nowhere with them: *Cháng* is written *Chang*, while *José* and *Beyoncé* keep theirs.
    ///
    /// - Parameter name: The name, with its capitals.
    /// - Returns: The plain spelling, or nil when the name keeps its own.
    internal func plainForm(of name: String) -> String? {
        let plain = SpellingKeys.withoutAccents(name)
        guard plain != name, frequent.contains(plain.lowercased()),
            !accented.contains(name.lowercased())
        else {
            return nil
        }
        return plain
    }
}
