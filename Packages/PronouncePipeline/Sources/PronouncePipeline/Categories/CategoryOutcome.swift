import PronounceKit

/// What the category step made (REQ-CAT-1, REQ-CAT-3, REQ-CAT-8).
internal struct CategoryOutcome: Sendable {
    /// Every entry, none of them a `topic`.
    internal var drafts: [EntryDraft] = []

    /// The kinds of each merge key's entries, the main one first (REQ-IDX-3).
    internal var kinds: [ExactText: [EntryKind]] = [:]

    /// The sound of each answered merge key's main meaning (REQ-IDX-3, D-420).
    internal var mainSounds: [ExactText: AmericanIPA] = [:]

    /// What no accepted answer covers, the most popular first (REQ-CAT-3).
    internal var questions: [CategoryQuestion] = []

    /// What it counted (REQ-CAT-8).
    internal var counts = CategoryCounts()

    /// The place of an entry's kind among its spelling's (REQ-IDX-3).
    ///
    /// - Parameter entryID: What makes it one entry.
    /// - Returns: 0 for the main kind.
    internal func rank(of entryID: EntryID) -> Int {
        kinds[ExactText(entryID.mergeKey)]?.firstIndex(of: entryID.kind) ?? 0
    }
}
