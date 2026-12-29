import Foundation

/// The order the lookup shows the entries of one search key in (REQ-FLOW-4, D-277, D-460), shared
/// by the app and by the merge, which leaves out only what the lookup answers (REQ-MRG-11).
public enum EntryOrder {
    /// The places of entries as the lookup shows them for a text: those spelled so ignoring case,
    /// then the rest, those with the most of its words first.
    ///
    /// A text without an accent says nothing of accents, since few people type them: *gdansk*
    /// begins with Gdańsk, not with an entry that is spelled without the accent (D-460).
    ///
    /// A rare name, which only the AI answers give, is not put before an entry of another kind for
    /// being spelled so in a text in small letters: "dont" begins with *don't*, not with the
    /// surname *Dont* (D-521).
    ///
    /// Of the first group, a text with a capital shows those spelled exactly so first: START shows
    /// START before start. A text in small letters says nothing of capitals, since the search
    /// field sets none (REQ-UI-5), so its first group keeps the order given, what most people
    /// mean first: *maria* shows the name Maria before the word maria. The build puts *start*
    /// before START (REQ-IDX-3, D-429, D-447).
    ///
    /// - Parameters:
    ///   - entries: The entries, in `sort` order.
    ///   - text: The text the spellings are compared with; spaces at its ends do not count.
    ///   - rareNamesLead: Whether a rare name is put before such an entry all the same (before
    ///     D-521).
    /// - Returns: The entries' places, from 0, in the lookup's order.
    public static func places(
        of entries: [Entry], typed text: String, rareNamesLead: Bool = false
    ) -> [Int] {
        let typed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        // D-460: with an accent in the text, the accents of a spelling count.
        let spellings = entries.map { SpellingKeys.compared($0.spelling, with: typed) }
        let isSmall = typed == typed.lowercased()
        let givesWay = isSmall && !rareNamesLead && entries.first?.kind != .name
        let asTyped = entries.indices.filter { index in
            SpellingKeys.sameIgnoringCase(spellings[index], typed)
                && !(givesWay && entries[index].isNameFromAIAlone)
        }
        var first = asTyped
        if !isSmall {
            // D-277: capitals included first, so START in capitals does not begin with start.
            let isExact = { (index: Int) in spellings[index] == typed }
            first = asTyped.filter(isExact) + asTyped.filter { !isExact($0) }
        }
        let placed = Set(first)
        return first
            + byWords(of: typed, entries.indices.filter { !placed.contains($0) }, of: entries)
    }

    /// Places in the order of how much of a text of several words their entries' spellings have
    /// (D-460): *Angelina Jolie* begins with Jolie, not with Voight, a name that is hers too.
    ///
    /// Of two that have as much, one that only its spaces part from the text comes first: "x box"
    /// begins with *Xbox*, not with the town *X'box* (D-521).
    ///
    /// - Parameters:
    ///   - text: The text.
    ///   - places: The places, in the order given.
    ///   - entries: The entries.
    /// - Returns: The places, those with the most of the text's words first, then those with the
    ///   fewest others, then those written so but for spaces, then in the order given; as they are
    ///   for a text of one word.
    private static func byWords(of text: String, _ places: [Int], of entries: [Entry]) -> [Int] {
        let typed = Set(SpellingKeys.tokens(text))
        guard typed.count > 1 else {
            return places
        }
        let joined = text.filter { !$0.isWhitespace }
        let ranks = places.map { place in
            let spelling = SpellingKeys.compared(entries[place].spelling, with: text)
            let own = SpellingKeys.tokens(spelling)
            let shared = own.count(where: typed.contains)
            let isJoined = SpellingKeys.sameIgnoringCase(
                spelling.filter { !$0.isWhitespace }, joined)
            return (-shared, own.count - shared, isJoined ? 0 : 1, place)
        }
        return ranks.sorted { $0 < $1 }.map(\.3)
    }
}
