import PronounceKit

@testable import PronounceFlow

/// What the tests read of a card's meanings.
extension EntryCard {
    /// The kinds of the card's lines, in order.
    internal var kinds: [EntryKind] { names.map(\.kind) }

    /// The context of a card that names one thing; empty for a card with more.
    internal var context: String { onlyMeaning?.context ?? "" }

    /// The detail of a card that names one thing; nil for a card with more.
    internal var detail: String? { onlyMeaning?.detail }

    /// The card's lines of what it names, as shown.
    internal var lines: [String] { names.map { DisplayTexts.namesLine(of: $0) } }
}
