import PronounceKit

/// One pronunciation an importer read from a row, with the spelling, kind, and tags it goes to.
internal struct ImportedPronunciation {
    /// The pronunciation, in the American English form.
    internal let ipa: AmericanIPA

    /// The spelling.
    internal let spelling: String

    /// The kind.
    internal let kind: EntryKind

    /// Its tags (P-ENT-3).
    internal let tags: [PronunciationTag]
}
