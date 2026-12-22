import PronounceKit

/// The meanings of one kind on a card: one line of what the card names (REQ-UI-10, D-396).
public struct KindMeanings: Sendable, Hashable {
    /// The kind.
    public let kind: EntryKind

    /// The meanings, at least one, in the dictionary's order.
    public let meanings: [CardMeaning]

    /// The meanings the closed line names: at most P-CAT-7.
    public var shown: ArraySlice<CardMeaning> { meanings.prefix(FlowConstants.meaningsShown) }

    /// How many meanings only the full list names; 0 when the line names them all.
    public var hiddenCount: Int { meanings.count - shown.count }

    /// Makes a line's meanings.
    ///
    /// - Parameters:
    ///   - kind: The kind.
    ///   - meanings: The meanings, at least one, all of the kind.
    public init(kind: EntryKind, meanings: [CardMeaning]) {
        self.kind = kind
        self.meanings = meanings
    }

    /// The lines of a card's meanings: one for each kind, in the order the kinds come in
    /// (REQ-UI-10).
    ///
    /// A meaning that says nothing but its kind is left out when another of its kind is there,
    /// and a person of whom nothing is said when the card has a name (D-412). Meanings that read
    /// the same are one: two surnames that differ only in accents, or a brand named for the
    /// spelling and one without a context.
    ///
    /// - Parameter meanings: The meanings, one for each entry, in the dictionary's order.
    /// - Returns: The lines.
    internal static func grouped(_ meanings: [CardMeaning]) -> [Self] {
        var kinds: [EntryKind] = []
        var ofKind: [EntryKind: [CardMeaning]] = [:]
        var seen: Set<CardMeaning> = []
        for meaning in meanings {
            if ofKind[meaning.kind] == nil {
                kinds.append(meaning.kind)
            }
            if seen.insert(meaning.asShown).inserted {
                ofKind[meaning.kind, default: []].append(meaning)
            }
        }
        return kinds.compactMap { kind in
            let all = ofKind[kind] ?? []
            let telling = all.filter { !$0.isOnlyKind }
            guard telling.isEmpty else {
                return Self(kind: kind, meanings: telling)
            }
            // "Person" alone adds nothing to "Name · surname and given name".
            return kind == .person && kinds.contains(.name)
                ? nil : Self(kind: kind, meanings: Array(all.prefix(1)))
        }
    }
}
