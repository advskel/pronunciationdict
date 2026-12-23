import PronounceKit

/// The meanings of one kind on a card: one line of what the card names (REQ-UI-10, D-396, D-430).
public struct KindMeanings: Sendable, Hashable {
    /// The kind, which tells the line from the card's others.
    public let kind: EntryKind

    /// The uses the card's sound has, of a word split by its parts of speech, which stand beside
    /// the line's tag; empty for any other line.
    public let uses: [WordUse]

    /// The meanings, in the dictionary's order: at least one, but for a word with uses, of which
    /// they are the articles.
    public let meanings: [CardMeaning]

    /// Whether what names the first meaning stands beside the tag, so that it is not named again
    /// under it; false for the articles of a word whose uses none of them explains.
    public let namesFirstBesideTag: Bool

    /// The meanings the closed line names: at most P-CAT-7.
    public var shown: ArraySlice<CardMeaning> { meanings.prefix(FlowConstants.meaningsShown) }

    /// How many meanings only the full list names; 0 when the line names them all.
    public var hiddenCount: Int { meanings.count - shown.count }

    /// How many things the line stands for: its uses, and the meanings that are not one of them.
    internal var count: Int {
        uses.count + meanings.count - (!uses.isEmpty && namesFirstBesideTag ? 1 : 0)
    }

    /// Makes a line's meanings.
    ///
    /// - Parameters:
    ///   - kind: The kind.
    ///   - meanings: The meanings, all of the kind.
    ///   - uses: The uses of a word split by its parts of speech.
    ///   - namesFirstBesideTag: Whether what names the first meaning stands beside the tag.
    public init(
        kind: EntryKind,
        meanings: [CardMeaning],
        uses: [WordUse] = [],
        namesFirstBesideTag: Bool = true
    ) {
        self.kind = kind
        self.uses = uses
        self.meanings = meanings
        self.namesFirstBesideTag = namesFirstBesideTag
    }

    /// The lines of a card's meanings: one for each kind, in the order they come in (REQ-UI-10).
    ///
    /// A word's uses and its articles share its line. A meaning that says nothing but its kind is
    /// left out when another of its kind is there, and a person of whom nothing is said when the
    /// card has a name (D-412). Meanings that read the same are one: two surnames that differ only
    /// in accents, or a brand named for the spelling and one without a context.
    ///
    /// - Parameter meanings: The meanings, one for each entry, in the dictionary's order.
    /// - Returns: The lines.
    internal static func grouped(_ meanings: [CardMeaning]) -> [Self] {
        var kinds: [EntryKind] = []
        var wordUses: [WordUse] = []
        var under: [EntryKind: [CardMeaning]] = [:]
        var seen: Set<CardMeaning> = []
        for meaning in meanings {
            if !kinds.contains(meaning.kind) {
                kinds.append(meaning.kind)
            }
            guard meaning.sense.isEmpty else {
                let use = WordUse(
                    sense: meaning.sense,
                    explainer: meaning.detail,
                    isExplainerFromAI: meaning.isDetailFromAI
                )
                wordUses += wordUses.contains(use) ? [] : [use]
                continue
            }
            if seen.insert(meaning.asShown).inserted {
                under[meaning.kind, default: []].append(meaning)
            }
        }
        return kinds.compactMap { kind in
            let all = under[kind] ?? []
            let telling = all.filter { !$0.isOnlyKind }
            if kind == .word, !wordUses.isEmpty {
                return line(of: wordUses, articles: telling)
            }
            guard telling.isEmpty else {
                return Self(kind: kind, meanings: telling)
            }
            // "Person" alone adds nothing to "Name, surname and given name".
            let isBesideName = kind == .person && kinds.contains(.name)
            return isBesideName ? nil : Self(kind: kind, meanings: Array(all.prefix(1)))
        }
    }

    /// The line of a word's uses and its articles.
    ///
    /// An article is about a thing, so the first one explains a noun that has no explainer, or the
    /// same one: *mate* ˈmɑteɪ is "noun (drink)" for the article "Mate (drink)", whose
    /// description then stands under the line. Any other article is named under it.
    ///
    /// - Parameters:
    ///   - uses: The uses, at least one.
    ///   - articles: The articles.
    /// - Returns: The line.
    private static func line(of uses: [WordUse], articles: [CardMeaning]) -> Self {
        let explained = uses.firstIndex { use in
            use.sense.contains(.noun)
                && (use.explainer == nil || use.explainer == articles.first?.qualifier)
        }
        guard let explained, let article = articles.first,
            let explainer = article.qualifier ?? article.title
        else {
            return Self(kind: .word, meanings: articles, uses: uses, namesFirstBesideTag: false)
        }
        var named = uses
        named[explained] = WordUse(
            sense: uses[explained].sense,
            explainer: explainer,
            isExplainerFromAI: article.showsDetailAsTitle && article.isDetailFromAI
        )
        return Self(kind: .word, meanings: articles, uses: named)
    }
}
