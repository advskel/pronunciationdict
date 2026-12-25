import PronounceKit

/// One pronunciation gathered for a record, with the tags of every row that gave it.
internal struct CollectedPronunciation {
    /// The pronunciation: American English IPA, or original-language IPA.
    internal let ipa: String

    /// Its language: American English, or the original language (`03` §6).
    internal var language: LanguageTag = .americanEnglish

    /// How the original language writes the word, if known (REQ-ENT-10).
    internal var written: NativeSpelling?

    /// Its tags, in first-seen order, each once.
    internal var tags: [PronunciationTag]
}
