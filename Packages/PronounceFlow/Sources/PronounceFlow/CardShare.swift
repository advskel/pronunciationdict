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

    /// The card key of the entries' spellings, which no two cards joined differ in.
    private let cardKey: String

    /// The search key of the entries' spellings: their letters alone.
    private let letters: String

    /// The places, among the result's entries, of those whose first pronunciation is the card's
    /// sound; they place the card (REQ-UI-9).
    internal private(set) var owners: [Int] = []

    /// The pronunciations the card shows of each of its entries, the card's own sound first, by
    /// the entry's place among the result's.
    private var shown: [Int: [Pronunciation]] = [:]

    /// Makes an empty share.
    ///
    /// - Parameter cardKey: The card key of its entries' spellings.
    private init(cardKey: String) {
        self.cardKey = cardKey
        letters = SpellingKeys.searchKey(cardKey)
    }

    /// The shares of a result's entries, one for each card (REQ-UI-9).
    ///
    /// Entries whose spellings have one card key are a group. In a group each sound that is some
    /// entry's first American English pronunciation has a card, and a pronunciation goes on the
    /// card of its own sound, else on the card of its entry's first.
    ///
    /// - Parameter entries: The entries, in `sort` order.
    /// - Returns: The shares, in no order.
    internal static func shares(of entries: [Entry]) -> [Self] {
        let groups = Dictionary(grouping: entries.indices) { index in
            SpellingKeys.cardKey(entries[index].spelling)
        }
        return groups.flatMap { shares(ofGroup: $0.value, cardKey: $0.key, in: entries) }
    }

    /// The shares of the entries that have one card key.
    ///
    /// - Parameters:
    ///   - group: The entries' places, in order.
    ///   - cardKey: The card key.
    ///   - entries: The result's entries.
    /// - Returns: The shares, in no order.
    private static func shares(ofGroup group: [Int], cardKey: String, in entries: [Entry])
        -> [Self]
    {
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
                shares[sound, default: Self(cardKey: cardKey)].shown[index] = pronunciations
            }
            shares[home]?.owners.append(index)
        }
        return Array(shares.values)
    }

    /// The cards' shares without those that would only repeat an earlier card: their sounds, and
    /// what they name, join that card's (REQ-UI-9, D-412, D-428).
    ///
    /// *Washington* is said two ways, and the state, the president, and the surname are each said
    /// both, so two cards would list the same things.
    ///
    /// - Parameters:
    ///   - shares: The shares, in the order of their cards.
    ///   - entries: The result's entries.
    /// - Returns: The shares that keep a card, in the same order.
    internal static func joined(_ shares: [Self], of entries: [Entry]) -> [Self] {
        var kept: [Self] = []
        for share in shares where !kept.contains(where: { share.isTwin(of: $0, in: entries) }) {
            let place = kept.firstIndex { share.repeats($0, in: entries) }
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
            isDetailFromAI: entry.isDetailFromAI,
            sense: entry.sense
        )
        // Some of a valid entry's pronunciations always make a valid entry.
        return kept ?? entry
    }

    /// Whether an entry names nothing but what another does (REQ-UI-9, D-428).
    ///
    /// Of a name the detail says only whether it is a surname, a given name, or both.
    ///
    /// - Parameters:
    ///   - entry: The entry.
    ///   - other: The other.
    /// - Returns: True when it says no more than the other's kind, or the same.
    private static func names(_ entry: Entry, as other: Entry) -> Bool {
        guard entry.kind == other.kind, entry.context == other.context, entry.sense == other.sense
        else {
            return false
        }
        return entry.kind == .name || entry.detail == nil || entry.detail == other.detail
    }

    /// Whether the card would only repeat an earlier one of the same spelling (REQ-UI-9).
    ///
    /// It does when each of its entries is on that card already (D-412), or adds nothing to it
    /// (D-428): one that says no more than a kind the earlier card describes one of, as the
    /// dictionaries' *Cerritos*, a place, does beside Cerritos, California; or the name alone,
    /// when the two cards' own sounds are nearly the same, as *Raleigh* ˈɹɔli does beside
    /// Raleigh, North Carolina, ˈɹɑli, or when something else is said both ways, as the pastry
    /// *croissant* is. A place or a person keeps its card, however little its sound differs:
    /// Peabody, Massachusetts, is ˈpibədi and the surname ˈpiˌbɑdi.
    ///
    /// - Parameters:
    ///   - earlier: The earlier card's share.
    ///   - entries: The result's entries.
    /// - Returns: True when it does.
    private func repeats(_ earlier: Self, in entries: [Entry]) -> Bool {
        guard cardKey == earlier.cardKey else {
            return false
        }
        let own = ownSound(in: entries)
        let isNear =
            earlier.ownSound(in: entries)
            .map { own?.isNearlySameBySyllable(as: $0) == true } ?? false
        let isSaidBothWays = shown.keys.contains { index in
            earlier.shown[index] != nil && entries[index].kind != .name
        }
        return shown.keys.allSatisfy { index in
            let entry = entries[index]
            let isDescribed =
                entry.isBare && entry.kind != .person
                && earlier.shown.keys.contains { other in
                    entries[other].kind == entry.kind && !entries[other].isBare
                }
            return earlier.shown[index] != nil || isDescribed
                || ((isNear || isSaidBothWays) && entry.kind == .name && entry.context.isEmpty)
        }
    }

    /// Whether the card is an earlier one again, of a spelling with the same letters: it is said
    /// the same and names nothing that card does not (REQ-UI-9, D-428), as *O'Brien* beside
    /// *Obrien*, *Dr.* beside *Dr*, and *it's* beside *its*.
    ///
    /// - Parameters:
    ///   - earlier: The earlier card's share.
    ///   - entries: The result's entries.
    /// - Returns: True when it is, and need not show.
    private func isTwin(of earlier: Self, in entries: [Entry]) -> Bool {
        guard cardKey != earlier.cardKey, letters == earlier.letters,
            let own = ownSound(in: entries), let other = earlier.ownSound(in: entries),
            own.isSameSound(as: other)
        else {
            return false
        }
        let named = earlier.shown.keys.map { entries[$0] }
        return shown.keys.map { entries[$0] }.allSatisfy { entry in
            named.contains { Self.names(entry, as: $0) }
        }
    }

    /// The card's own sound: the first American English pronunciation of its first owner.
    ///
    /// - Parameter entries: The result's entries.
    /// - Returns: The sound, or nil for an entry without one.
    private func ownSound(in entries: [Entry]) -> AmericanIPA? {
        owners.first.flatMap { entries[$0].pronunciations.lazy.compactMap(\.americanIPA).first }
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
