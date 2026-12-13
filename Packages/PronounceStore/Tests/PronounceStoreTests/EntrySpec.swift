import PronounceKit

/// The makings of one sample entry.
internal struct EntrySpec {
    /// The spelling.
    internal let spelling: String

    /// The kind.
    internal let kind: EntryKind

    /// The context, empty for a word or a name.
    internal let context: String

    /// The place in `sort` order.
    internal var sort = 0

    /// The search keys.
    internal let keys: [String]

    /// The pronunciations.
    internal let prons: [Pronunciation]

    /// The same makings at another place in `sort` order.
    ///
    /// - Parameter place: The place.
    /// - Returns: The makings with that `sort`.
    internal func placed(at place: Int) -> Self {
        var copy = self
        copy.sort = place
        return copy
    }
}
