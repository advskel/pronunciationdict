import PronounceKit

/// One row of the drop list: a pronunciation that is wrong in its source and that no rule
/// catches, approved by the owner (REQ-MRG-10, D-188).
internal struct DropRow: Sendable, Hashable {
    /// The row's line in the file, from 1; the header is line 1.
    internal let line: Int

    /// The spelling of the entry it names.
    internal let spelling: String

    /// The entry's kind.
    internal let kind: EntryKind

    /// The entry's context; empty for a `word` or a `name`.
    internal let context: String

    /// The pronunciation's language.
    internal let language: LanguageTag

    /// The pronunciation's IPA, as the source's record gives it.
    internal let ipa: String

    /// A source that gives it.
    internal let source: SourceCode

    /// Why it is wrong.
    internal let reason: String

    /// A link that shows it is wrong, with a line number for a file.
    internal let link: String

    /// The date the row was checked, YYYY-MM-DD.
    internal let checked: String

    /// Whether a spelling is the one the row names, among the entries of its merge key, kind,
    /// and context: the same accents, and in capitals only when the row's is (D-189, D-227).
    ///
    /// - Parameter spelling: An entry's spelling.
    /// - Returns: True when the forms of the two spellings are the same.
    internal func names(_ spelling: String) -> Bool {
        SpellingForm.of(spelling) == SpellingForm.of(self.spelling)
    }
}
