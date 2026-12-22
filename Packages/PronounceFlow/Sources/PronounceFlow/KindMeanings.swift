import PronounceKit

/// The meanings of one kind on a card, and for words of one sense: one line of what the card
/// names (REQ-UI-10, D-396, D-430).
public struct KindMeanings: Sendable, Hashable {
    /// What tells a card's lines apart.
    public struct Heading: Sendable, Hashable {
        /// The kind.
        public let kind: EntryKind

        /// The parts of speech of a word split by them; empty for any other line.
        public let sense: [PronunciationTag]
    }

    /// The kind.
    public let kind: EntryKind

    /// The parts of speech of a word split by them, which the line's tag says; empty for any other
    /// line.
    public let sense: [PronunciationTag]

    /// What tells the line from the card's others.
    public var heading: Heading { Heading(kind: kind, sense: sense) }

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
    ///   - sense: The parts of speech of a word split by them.
    public init(kind: EntryKind, meanings: [CardMeaning], sense: [PronunciationTag] = []) {
        self.kind = kind
        self.sense = sense
        self.meanings = meanings
    }

    /// The lines of a card's meanings: one for each kind, and for words one for each sense, in the
    /// order they come in (REQ-UI-10).
    ///
    /// A word without a sense, such as an article on *Bow tie*, stands in the first word's line. A
    /// meaning that says nothing but its kind is left out when another of its line is there, and
    /// a person of whom nothing is said when the card has a name (D-412). Meanings that read the
    /// same are one: two surnames that differ only in accents, or a brand named for the spelling
    /// and one without a context.
    ///
    /// - Parameter meanings: The meanings, one for each entry, in the dictionary's order.
    /// - Returns: The lines.
    internal static func grouped(_ meanings: [CardMeaning]) -> [Self] {
        let mainSense = meanings.first { !$0.sense.isEmpty }?.sense ?? []
        var headings: [Heading] = []
        var under: [Heading: [CardMeaning]] = [:]
        var seen: Set<CardMeaning> = []
        for meaning in meanings {
            let own = Heading(
                kind: meaning.kind,
                sense: meaning.kind == .word && meaning.sense.isEmpty ? mainSense : meaning.sense)
            if under[own] == nil {
                headings.append(own)
            }
            if seen.insert(meaning.asShown).inserted {
                under[own, default: []].append(meaning)
            }
        }
        return headings.compactMap { heading in
            let all = under[heading] ?? []
            let telling = all.filter { !$0.isOnlyKind }
            guard telling.isEmpty else {
                return Self(kind: heading.kind, meanings: telling, sense: heading.sense)
            }
            // "Person" alone adds nothing to "Name · surname and given name".
            let isBesideName = heading.kind == .person && headings.contains { $0.kind == .name }
            return isBesideName
                ? nil
                : Self(kind: heading.kind, meanings: Array(all.prefix(1)), sense: heading.sense)
        }
    }
}
