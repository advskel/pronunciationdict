import PronounceKit

/// The part of a result's entries that one card shows: each entry that has the card's sound, with
/// only the pronunciations that go on the card (REQ-UI-9, D-396).
internal struct CardShare {
    /// What a card stands for.
    private enum Sound: Hashable {
        /// A sound that is some entry's first American English pronunciation.
        case first(SameSoundKey)

        /// An entry without an American English pronunciation, by its place among the entries.
        ///
        /// The merge makes none (D-150), but the entry model allows one.
        case entry(Int)
    }

    /// The places, among the result's entries, of those whose first pronunciation is the card's
    /// sound; they place the card (REQ-UI-9).
    internal private(set) var owners: [Int] = []

    /// The pronunciations the card shows of each of its entries, the card's own sound first, by
    /// the entry's place among the result's.
    private var shown: [Int: [Pronunciation]] = [:]

    /// The shares of a result's entries, one for each card (REQ-UI-9).
    ///
    /// Entries whose spellings have one merge key are a group. In a group each sound that is some
    /// entry's first American English pronunciation has a card, and a pronunciation goes on the
    /// card of its own sound, else on the card of its entry's first.
    ///
    /// - Parameter entries: The entries, in `sort` order.
    /// - Returns: The shares, in no order.
    internal static func shares(of entries: [Entry]) -> [Self] {
        let groups = Dictionary(grouping: entries.indices) { index in
            SpellingKeys.mergeKey(entries[index].spelling)
        }
        return groups.values.flatMap { shares(ofGroup: $0, in: entries) }
    }

    /// The shares of the entries that have one merge key.
    ///
    /// - Parameters:
    ///   - group: The entries' places, in order.
    ///   - entries: The result's entries.
    /// - Returns: The shares, in no order.
    private static func shares(ofGroup group: [Int], in entries: [Entry]) -> [Self] {
        // D-215: two forms are the same sound as the forms of the whole group link them.
        let keys = SameSoundKey.cardKeys(
            of: group.flatMap { entries[$0].pronunciations.compactMap(\.americanIPA) })
        let homes = group.map { index in
            let first = entries[index].pronunciations.lazy.compactMap(\.americanIPA).first
            return first.flatMap { keys[$0] }.map(Sound.first) ?? .entry(index)
        }
        let carded = Set(homes)
        var shares: [Sound: Self] = [:]
        for (index, home) in zip(group, homes) {
            let entry = entries[index]
            let parts = Dictionary(grouping: entry.pronunciations) { pronunciation in
                let own = pronunciation.americanIPA.flatMap { keys[$0] }.map(Sound.first)
                return own.flatMap { carded.contains($0) ? $0 : nil } ?? home
            }
            for (sound, pronunciations) in parts {
                shares[sound, default: Self()].shown[index] = pronunciations
            }
            shares[home]?.owners.append(index)
        }
        return Array(shares.values)
    }

    /// The cards' shares without those whose entries are all on an earlier card: the sounds of
    /// such a one join that card's (REQ-UI-9, D-412).
    ///
    /// *Washington* is said two ways, and the state, the president, and the surname are each said
    /// both, so two cards would list the same things.
    ///
    /// - Parameter shares: The shares, in the order of their cards.
    /// - Returns: The shares that keep a card, in the same order.
    internal static func joined(_ shares: [Self]) -> [Self] {
        var kept: [Self] = []
        for share in shares {
            let place = kept.firstIndex { earlier in
                share.shown.keys.allSatisfy { earlier.shown[$0] != nil }
            }
            if let place {
                // The earlier card's own sound stays first in every entry, so that a favorite's
                // copy makes the same card again (REQ-USR-2).
                kept[place].shown.merge(share.shown) { $0 + $1 }
            } else {
                kept.append(share)
            }
        }
        return kept
    }

    /// An entry with other pronunciations: some of its own, or all in another order.
    ///
    /// - Parameters:
    ///   - entry: The entry.
    ///   - pronunciations: Those to show, at least one, in their order.
    /// - Returns: The entry with them.
    private static func entry(_ entry: Entry, showing pronunciations: [Pronunciation]) -> Entry {
        guard pronunciations != entry.pronunciations else {
            return entry
        }
        let kept = try? Entry(
            spelling: entry.spelling,
            kind: entry.kind,
            pronunciations: pronunciations,
            context: entry.context,
            detail: entry.detail,
            isDetailFromAI: entry.isDetailFromAI
        )
        // Some of a valid entry's pronunciations always make a valid entry.
        return kept ?? entry
    }

    /// The card's entries, each with only the pronunciations the card shows.
    ///
    /// - Parameter entries: The result's entries, in `sort` order.
    /// - Returns: The card's, in the same order.
    internal func entries(of entries: [Entry]) -> [Entry] {
        shown.sorted { $0.key < $1.key }
            .map { index, pronunciations in Self.entry(entries[index], showing: pronunciations) }
    }
}
