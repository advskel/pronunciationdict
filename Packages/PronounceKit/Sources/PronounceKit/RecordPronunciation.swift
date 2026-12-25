/// One pronunciation of a record (`04` §2).
///
/// A record checks its pronunciations when it is made, so this value alone is not checked.
public struct RecordPronunciation: Sendable, Hashable {
    /// The pronunciation in its stored form; empty for a native form without a sound
    /// (REQ-ENT-10).
    public let ipa: String

    /// How its language writes the entry, if known (REQ-ENT-10).
    public let written: NativeSpelling?

    /// `en-US` by default, or the language of an original-language pronunciation.
    public let language: LanguageTag

    /// `local`, `self`, or `original`, or nil for the merge to assign (`04` §2).
    public let label: PronunciationLabel?

    /// Its tags (P-ENT-3), which the merge turns into the note.
    public let tags: [PronunciationTag]

    /// False only for an AI answer that nobody has checked.
    public let reviewed: Bool

    /// Makes a pronunciation for a record.
    ///
    /// - Parameters:
    ///   - ipa: The pronunciation.
    ///   - language: Its language.
    ///   - label: Its label, or nil.
    ///   - tags: Its tags.
    ///   - reviewed: Whether a person has checked it.
    ///   - written: How its language writes the entry, if known.
    public init(
        ipa: String,
        language: LanguageTag = .americanEnglish,
        label: PronunciationLabel? = nil,
        tags: [PronunciationTag] = [],
        reviewed: Bool = true,
        written: NativeSpelling? = nil
    ) {
        self.ipa = ipa
        self.language = language
        self.label = label
        self.tags = tags
        self.reviewed = reviewed
        self.written = written
    }
}
