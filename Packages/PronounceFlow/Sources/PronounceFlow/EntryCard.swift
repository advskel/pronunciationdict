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

    /// For an entry the lookup built, the spellings it was built from, which the card names as
    /// "from *base*" or "from *part* + *part*" (REQ-UI-15, D-248); empty otherwise.
    public let builtFrom: [String]

    /// The entries the card shows: one, or a word and then a name that share it (D-125).
    ///
    /// A favorite keeps a copy of them (REQ-USR-2, D-251).
    public let entries: [Entry]

    /// Makes a card.
    ///
    /// - Parameters:
    ///   - position: The card's place in the result.
    ///   - spelling: The spelling.
    ///   - kinds: The kinds.
    ///   - context: The context.
    ///   - detail: The detail, if any.
    ///   - pronunciations: The pronunciations.
    ///   - builtFrom: What a built entry was built from; empty for others.
    ///   - entries: The entries the card shows.
    public init(
        position: Int,
        spelling: String,
        kinds: [EntryKind],
        context: String,
        detail: String?,
        pronunciations: [CardPronunciation],
        builtFrom: [String] = [],
        entries: [Entry] = []
    ) {
        self.position = position
        self.spelling = spelling
        self.kinds = kinds
        self.context = context
        self.detail = detail
        self.pronunciations = pronunciations
        self.builtFrom = builtFrom
        self.entries = entries
    }
}
