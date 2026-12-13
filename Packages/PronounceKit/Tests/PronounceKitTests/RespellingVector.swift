import Testing

/// One row of the respelling table of `03` §7: a word, its IPA, and its respelling.
internal struct RespellingVector: Sendable, CustomTestStringConvertible {
    /// The word, as spelled.
    internal let word: String

    /// Its pronunciation, already in the stored form.
    internal let ipa: String

    /// Its respelling.
    internal let respelling: String

    /// The row as the suite prints it: "Peabody ˈpibədi → PEE-buh-dee".
    internal var testDescription: String { "\(word) \(ipa) → \(respelling)" }
}
