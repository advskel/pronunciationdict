import PronounceKit

/// One line of Moby's file, read (`05` §3, `03` §3.5).
internal struct MobyLine {
    /// The pronunciation.
    internal let ipa: AmericanIPA

    /// The headword, with spaces for underscores.
    internal let spelling: String

    /// The kind its capitals give (D-180).
    internal let kind: EntryKind

    /// The tag its part-of-speech mark gives, if any.
    internal let tags: [PronunciationTag]
}
