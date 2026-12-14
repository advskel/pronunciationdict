import PronounceKit

/// One pronunciation gathered for a record, with the tags of every row that gave it.
internal struct CollectedPronunciation {
    /// The pronunciation, in the American English form.
    internal let ipa: String

    /// Its tags, in first-seen order, each once.
    internal var tags: [PronunciationTag]
}
