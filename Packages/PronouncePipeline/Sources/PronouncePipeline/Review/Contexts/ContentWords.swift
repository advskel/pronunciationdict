import PronounceKit

/// The words that carry a text's meaning, by their first letters, so that a description and what
/// a source says can be compared by the words they share (REQ-REV-8, REQ-REV-11).
///
/// It decides only what is shown first and which hidden lines are certain; whether a description
/// is right is the reviewer's to say.
internal enum ContentWords {
    /// The words of a text.
    ///
    /// - Parameter text: The text.
    /// - Returns: The first letters of each word of four letters or more, folded.
    internal static func of(_ text: String) -> Set<String> {
        Set(
            SpellingKeys.tokens(text)
                .filter { $0.count >= PipelineConstants.shortestContentWord }
                .map { String($0.prefix(PipelineConstants.contentWordLetters)) })
    }

    /// The words of a described entry's description and context that are not its own name.
    ///
    /// - Parameter entry: The entry.
    /// - Returns: The words.
    internal static func about(_ entry: DescribedEntry) -> Set<String> {
        of(entry.detail).union(of(entry.context)).subtracting(of(entry.spelling))
    }
}
