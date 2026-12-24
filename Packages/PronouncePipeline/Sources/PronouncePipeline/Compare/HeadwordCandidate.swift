/// A spelling that the word frequency list or a private reference has and the dictionary lacks
/// (REQ-GEN-1, D-446).
internal struct HeadwordCandidate: Sendable {
    /// The best rank of the word frequency list's words with its key, if any.
    internal var rank: Int?

    /// The spellings that lead to it: the list's word, then the references'.
    internal var spellings: [String] = []

    /// The references that have it.
    internal var references: Set<ReferencePlace> = []

    /// Which part of the list it is in.
    internal var group: HeadwordGroup {
        if rank != nil {
            .frequency
        } else if references.count > 1 {
            .both
        } else if references.contains(.first) {
            .firstOnly
        } else {
            .secondOnly
        }
    }

    /// Picks Wiktionary's spelling: one that led here, else Wiktionary's first.
    ///
    /// - Parameter entries: Wiktionary's headwords and interjections with its key, in the file's
    ///   order.
    /// - Returns: The line, a `name` when Wiktionary has the spelling only as a proper noun, or
    ///   nil without a headword.
    internal func line(from entries: [WiktionaryHeadword]) -> MissingHeadword? {
        let headwords = entries.filter(\.isHeadword)
        let written = spellings.lazy.compactMap { spelling in
            headwords.first { $0.spelling == spelling }
        }
        guard let spelling = (written.first ?? headwords.first)?.spelling else {
            return nil
        }
        let isName = headwords.allSatisfy { $0.spelling != spelling || $0.isProperNoun }
        // D-345, D-461: a spelling without a vowel letter is a sound when it is an interjection.
        let isSound =
            !GapFilter.hasVowelLetter(spelling)
            && entries.contains { $0.spelling == spelling && $0.isInterjection }
        return MissingHeadword(
            spelling: spelling, isName: isName, isSound: isSound, group: group, rank: rank)
    }
}
