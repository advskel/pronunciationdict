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
    internal var lines: [String] { names.map(\.text) }
}

/// What the tests read of a line.
extension KindMeanings {
    /// The tag, a word's uses, then every name the closed line gives, with semicolons between
    /// them.
    internal var text: String {
        let isUsed = !uses.isEmpty && namesFirstBesideTag
        let titles = shown.dropFirst(isUsed ? 1 : 0).compactMap { DisplayTexts.title(of: $0) }
        let parts = [
            DisplayTexts.tag(of: self), DisplayTexts.uses(of: self) ?? "",
            titles.joined(separator: "; "),
        ]
        return parts.filter { !$0.isEmpty }.joined(separator: " · ")
    }
}
