/// What the category step counted, for the build report (REQ-CAT-8).
internal struct CategoryCounts: Hashable, Sendable {
    /// The spellings an accepted answer covers.
    internal var spellings = 0

    /// The topics an accepted answer covers.
    internal var topics = 0

    /// The answers that name a sound the dictionary does not have any more (REQ-CAT-4).
    internal var staleSounds = 0

    /// The answers for spellings that lack a kind a source decides for the very same spelling:
    /// that of an entry whose context is the spelling, persons aside.
    internal var differing = 0
}
