import PronounceKit

/// One pronunciation of one record, placed in the entry it joins.
internal struct MergeUnit: Sendable {
    /// The record's source.
    internal let source: SourceCode

    /// The source's profile.
    internal let profile: SourceProfile

    /// The record's spelling.
    internal let spelling: String

    /// The record's detail, if any.
    internal let detail: String?

    /// The record's reference, such as a Wikipedia article's title, if any (D-158).
    internal var reference: String?

    /// The pronunciation.
    internal let pronunciation: RecordPronunciation

    /// What it must share with another to be joined (REQ-MRG-2, REQ-MRG-7).
    internal let identity: PronunciationIdentity

    /// Its place among its record's pronunciations, from 0, which an entry of AI answers alone
    /// keeps (D-360) and which breaks ties (D-426).
    internal var position = 0

    /// Whether it comes from an article or a word that joined a plain entry, and so does not
    /// change the entry's own order (REQ-CAT-4, REQ-CAT-5, D-415, D-426).
    internal var isBehind = false

    /// Whether it is an answer of `world-names`, which adds a name and changes nothing (D-470).
    internal var isAddedName = false

    /// Whether it is a native form that only the search key gives the name (D-475).
    internal var isPlaced = false

    /// Whether it is of a language that an English entry says the name comes from (D-482).
    internal var isOfOrigin = false
}
