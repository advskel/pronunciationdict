import PronounceKit

/// One card of a result: an entry, or a word and a name that share a card (REQ-UI-9, REQ-UI-10,
/// D-125).
public struct EntryCard: Sendable, Hashable {
    /// The card's place in the result, from 0.
    public let position: Int

    /// The spelling shown.
    public let spelling: String

    /// The kinds shown: one, or `word` and `name` for a shared card.
    public let kinds: [EntryKind]

    /// The context, empty for a `word` or `name` (P-ENT-5).
    public let context: String

    /// The detail, if any.
    public let detail: String?

    /// The pronunciations, in display order.
    public let pronunciations: [CardPronunciation]

    /// Makes a card.
    ///
    /// - Parameters:
    ///   - position: The card's place in the result.
    ///   - spelling: The spelling.
    ///   - kinds: The kinds.
    ///   - context: The context.
    ///   - detail: The detail, if any.
    ///   - pronunciations: The pronunciations.
    public init(
        position: Int,
        spelling: String,
        kinds: [EntryKind],
        context: String,
        detail: String?,
        pronunciations: [CardPronunciation]
    ) {
        self.position = position
        self.spelling = spelling
        self.kinds = kinds
        self.context = context
        self.detail = detail
        self.pronunciations = pronunciations
    }
}
