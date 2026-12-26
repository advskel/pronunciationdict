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

    /// The places of the pronunciations the card shows of each of its entries, in the entry's own
    /// order, by the entry's place among the result's.
    private var shown: [Int: [Int]] = [:]

    /// The places of the names that have the card's sound too, but show it on their own card
    /// (D-498).
    private var absent: Set<Int> = []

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
    /// card of its own sound, else on the card of its entry's first. A surname or given name stays
    /// off a card that only words in small letters make, with that sound on its own card: *Yang*,
    /// YAHNG and also YANG, is not on the card of *yang* (D-498).
    ///
    /// - Parameters:
    ///   - entries: The entries, in `sort` order.
    ///   - sharesNames: Whether a name is on the card of a small word all the same (before D-498).
    /// - Returns: The shares, in no order.
    internal static func shares(of entries: [Entry], sharesNames: Bool) -> [Self] {
        let groups = Dictionary(grouping: entries.indices) { index in
            SpellingKeys.cardKey(entries[index].spelling)
        }
        return groups.flatMap { cardKey, group in
            shares(ofGroup: group, cardKey: cardKey, in: entries, sharesNames: sharesNames)
        }
    }

    /// The shares of the entries that have one card key.
    ///
    /// - Parameters:
    ///   - group: The entries' places, in order.
    ///   - cardKey: The card key.
    ///   - entries: The result's entries.
    ///   - sharesNames: Whether a name is on the card of a small word all the same.
    /// - Returns: The shares, in no order.
    private static func shares(
        ofGroup group: [Int], cardKey: String, in entries: [Entry], sharesNames: Bool
    ) -> [Self] {
        // D-215, D-464: two forms are the same sound as the forms of the whole group link them, and
        // so are two that read the same.
        let keys = SameSoundKey.readingKeys(
            of: group.flatMap { entries[$0].pronunciations.compactMap(\.americanIPA) })
        let homes = group.map { index in
            let first = entries[index].pronunciations.lazy.compactMap(\.americanIPA).first
            return first.flatMap { keys[$0] }.map(Sound.first) ?? .entry(index)
        }
        let carded = Set(homes)
        let named = Set(zip(group, homes).filter { !isSmallWord(entries[$0.0]) }.map(\.1))
        var shares: [Sound: Self] = [:]
        for (index, home) in zip(group, homes) {
            let pronunciations = entries[index].pronunciations
            let isPlainName = entries[index].kind == .name && entries[index].context.isEmpty
            // D-498: a name's own card is one that something other than a small word makes too.
            let open = isPlainName && !sharesNames ? named : carded
            let parts = Dictionary(grouping: pronunciations.indices) { place in
                let own = pronunciations[place].americanIPA.flatMap { keys[$0] }.map(Sound.first)
                guard let own, carded.contains(own) else {
                    return home
                }
                if !open.contains(own) {
                    shares[own, default: Self(cardKey: cardKey)].absent.insert(index)
                    return home
                }
                return own
            }
            for (sound, places) in parts {
                shares[sound, default: Self(cardKey: cardKey)].shown[index] = places
            }
            shares[home]?.owners.append(index)
        }
        return Array(shares.values)
    }

    /// Whether an entry is a word in small letters, without a context (D-498).
    ///
    /// - Parameter entry: The entry.
    /// - Returns: True for *yang*, false for *Yang* and for the word *Yankee*.
    private static func isSmallWord(_ entry: Entry) -> Bool {
        entry.kind == .word && entry.context.isEmpty
            && entry.spelling == entry.spelling.lowercased()
    }

    /// The cards' shares without those that would only repeat an earlier card: their sounds, and
    /// what they name, join that card's (REQ-UI-9, D-412, D-428).
    ///
    /// *Washington* is said two ways, and the state, the president, and the surname are each said
    /// both, so two cards would list the same things. The card keeps the earlier one's place, and
    /// its own sound is that of what it names first (D-463): *Even*, typed with a capital, shows
    /// the word's EE-vuhn, and the name's uh-VEN after it.
    ///
    /// - Parameters:
    ///   - shares: The shares, in the order of their cards.
    ///   - entries: The result's entries.
    /// - Returns: The shares that keep a card, in the same order.
    internal static func joined(_ shares: [Self], of entries: [Entry]) -> [Self] {
        var kept: [Self] = []
        for share in shares {
            let isTwin = kept.contains { earlier in
                share.isTwin(of: earlier, among: kept, in: entries)
            }
            guard !isTwin else {
                continue
            }
            let place = kept.firstIndex { share.repeats($0, in: entries) }
            if let place {
                // D-463: each entry has its pronunciations in its own order, so the first one's
                // first is the card's own sound.
                kept[place].shown.merge(share.shown) { ($0 + $1).sorted() }
                kept[place].absent.formUnion(share.absent)
            } else {
                kept.append(share)
            }
        }
        return kept
    }

    /// An entry with only some of its pronunciations.
    ///
    /// - Parameters:
    ///   - entry: The entry.
    ///   - places: The places of those to show, at least one, in order.
    /// - Returns: The entry with them.
    private static func entry(_ entry: Entry, showing places: [Int]) -> Entry {
        guard places.count < entry.pronunciations.count else {
            return entry
        }
        let kept = try? Entry(
            spelling: entry.spelling,
            kind: entry.kind,
            pronunciations: places.map { entry.pronunciations[$0] },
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
    /// Of a name the detail says only whether it is a surname, a given name, or both. An entry
    /// without a sense or a detail says no more than any other of its kind and context: *viz.*
    /// names nothing but what *viz*, the adverb, does.
    ///
    /// - Parameters:
    ///   - entry: The entry.
    ///   - other: The other.
    /// - Returns: True when it says no more than the other's kind, or the same.
    private static func names(_ entry: Entry, as other: Entry) -> Bool {
        guard entry.kind == other.kind, entry.context == other.context else {
            return false
        }
        if entry.sense.isEmpty, entry.detail == nil {
            return true
        }
        return entry.sense == other.sense
            && (entry.kind == .name || entry.detail == nil || entry.detail == other.detail)
    }

    /// Whether the card would only repeat an earlier one of the same spelling (REQ-UI-9).
    ///
    /// It does when each of its entries is on that card already (D-412), or adds nothing to it
    /// (D-428): one that says no more than a kind the earlier card describes one of, as the
    /// dictionaries' *Cerritos*, a place, does beside Cerritos, California, or *Warhol*, a person,
    /// beside Andy Warhol (D-465); or the name alone, when the two cards' own sounds are nearly
    /// the same, as *Raleigh* ˈɹɔli does beside Raleigh, North Carolina, ˈɹɑli, or when something
    /// else is said both ways, as the pastry *croissant* is. A place or a person that is named
    /// keeps its card, however little its sound differs: Peabody, Massachusetts, is ˈpibədi and
    /// the surname ˈpiˌbɑdi.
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
                entry.isBare
                && earlier.shown.keys.contains { other in
                    entries[other].kind == entry.kind && !entries[other].isBare
                }
            return earlier.shown[index] != nil || isDescribed
                || ((isNear || isSaidBothWays) && entry.kind == .name && entry.context.isEmpty)
        }
    }

    /// Whether the card is an earlier one again, of a spelling with the same letters: it is said or
    /// reads the same and names nothing that card does not (REQ-UI-9, D-428, D-464), as *O'Brien*
    /// beside *Obrien*, *Dr.* beside *Dr*, and *it's* beside *its*.
    ///
    /// No ɝ is read as ɚ here, as it is within one spelling: *per cent*, PUR SENT, keeps its card
    /// beside *percent*, per-SENT.
    ///
    /// Beside a word split by its parts of speech, a spelling that does not say which it is, as
    /// *viz.* beside *viz*, must also have no sound that the earlier cards lack: *secondhand* has
    /// one that *second hand* has not, and keeps its card.
    ///
    /// A name that keeps the card's sound on its own card counts as on it: *T'ang* stays with
    /// *Tang* (D-498).
    ///
    /// - Parameters:
    ///   - earlier: The earlier card's share.
    ///   - kept: Every earlier card's share.
    ///   - entries: The result's entries.
    /// - Returns: True when it is, and need not show.
    private func isTwin(of earlier: Self, among kept: [Self], in entries: [Entry]) -> Bool {
        guard cardKey != earlier.cardKey, letters == earlier.letters,
            let own = ownSound(in: entries), let other = earlier.ownSound(in: entries),
            own.isSameSound(as: other)
                || RespellingConverter.respell(own) == RespellingConverter.respell(other)
        else {
            return false
        }
        let mine = shown.keys.map { entries[$0] }
        let named = earlier.absent.union(earlier.shown.keys).map { entries[$0] }
        guard mine.allSatisfy({ entry in named.contains { Self.names(entry, as: $0) } }) else {
            return false
        }
        let isBesideSplitWord =
            mine.allSatisfy(\.sense.isEmpty) && named.contains { !$0.sense.isEmpty }
        return !isBesideSplitWord
            || addsNoSound(to: kept.filter { $0.letters == letters }, in: entries)
    }

    /// Whether each of the card's American English sounds is on one of some other cards.
    ///
    /// - Parameters:
    ///   - others: The other cards' shares.
    ///   - entries: The result's entries.
    /// - Returns: True when they have them all.
    private func addsNoSound(to others: [Self], in entries: [Entry]) -> Bool {
        let own = sounds(in: entries)
        let heard = others.flatMap { $0.sounds(in: entries) }
        let keys = SameSoundKey.readingKeys(of: own + heard)
        return Set(own.map { keys[$0] }).isSubset(of: heard.map { keys[$0] })
    }

    /// The card's American English pronunciations, its own sound first (D-463).
    ///
    /// - Parameter entries: The result's entries.
    /// - Returns: The pronunciations, in the order of the entries.
    private func sounds(in entries: [Entry]) -> [AmericanIPA] {
        self.entries(of: entries).flatMap(\.pronunciations).compactMap(\.americanIPA)
    }

    /// The card's own sound: the first American English pronunciation it shows (D-463).
    ///
    /// - Parameter entries: The result's entries.
    /// - Returns: The sound, or nil for an entry without one.
    private func ownSound(in entries: [Entry]) -> AmericanIPA? {
        sounds(in: entries).first
    }

    /// The card's entries, each with only the pronunciations the card shows.
    ///
    /// - Parameter entries: The result's entries, in `sort` order.
    /// - Returns: The card's, in the same order.
    internal func entries(of entries: [Entry]) -> [Entry] {
        shown.sorted { $0.key < $1.key }
            .map { index, places in Self.entry(entries[index], showing: places) }
    }
}
