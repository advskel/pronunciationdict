import PronounceKit

/// Whether the title of an article, an entry's context, names the thing that a corrected
/// description tells of (REQ-REV-12, D-455).
///
/// An article can pronounce a word that is not its subject: *Keauhou* came from the article about
/// a person who was born there, and *cholic* from the one about colic.
internal enum ArticleTitle {
    /// The words of a title that say nothing of what it names.
    private static let articles: Set<String> = ["a", "an", "the"]

    /// The word that puts something else before the name: *Battle of Sluys*.
    private static let preposition = "of"

    /// Whether a title names what a description of a spelling tells of.
    ///
    /// It does when it is the spelling, but for an article or a number; when the spelling ends it,
    /// as *Radio Shabelle*; or when the spelling begins it and the rest is told by the description
    /// too, as *Robben Island* is, "Island near Cape Town, South Africa".
    ///
    /// - Parameters:
    ///   - title: The title.
    ///   - spelling: The spelling.
    ///   - detail: The description.
    /// - Returns: True when it does; false for *Colic* of *cholic*, for *Battle of Sluys* of the
    ///   town, and for *Leicester Square tube station* of the square.
    internal static func isOf(_ title: String, spelling: String, told detail: String) -> Bool {
        let own = SpellingKeys.tokens(spelling)
        let words = SpellingKeys.tokens(String(title.prefix { $0 != "(" }))
        let start = words.indices.first { words[$0...].starts(with: own) }
        guard let start, !own.isEmpty else {
            return false
        }
        let before = words[..<start]
        let after = words[(start + own.count)...]
        if after.allSatisfy(isEmpty) {
            return before.last != preposition
        }
        return before.allSatisfy(isEmpty)
            && !ContentWords.of(after.joined(separator: " "))
                .isDisjoint(with: ContentWords.of(detail))
    }

    /// Whether a word of a title says nothing of what it names.
    ///
    /// - Parameter word: The word, folded.
    /// - Returns: True for an article or a number.
    private static func isEmpty(_ word: String) -> Bool {
        articles.contains(word) || word.allSatisfy(\.isNumber)
    }
}
