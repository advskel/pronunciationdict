import PronounceKit

/// Puts what is general before its examples on each card (REQ-IDX-3, D-452): the plain word or name
/// before the people and the characters who have it, the name *Ali* before Muhammad Ali.
///
/// It changes the order only among a spelling's entries whose first sounds share a card (REQ-UI-9,
/// D-464). So the sound that comes first stays: Patrick Swayze's own ˈsweɪzi before the surname's
/// sweɪz (D-448).
internal enum GeneralFirst {
    /// Whether an entry is a plain word or name.
    ///
    /// - Parameter entry: The entry.
    /// - Returns: True when it is.
    private static func isGeneral(_ entry: Entry) -> Bool {
        [.word, .name].contains(entry.kind) && entry.context.isEmpty
    }

    /// Whether an entry is a person or a character, whose name is an example of the plain one.
    ///
    /// - Parameter entry: The entry.
    /// - Returns: True when it is.
    private static func isExample(_ entry: Entry) -> Bool {
        [.person, .fiction].contains(entry.kind)
    }

    /// Puts the entries in that order.
    ///
    /// - Parameter entries: The entries, in the rest of REQ-IDX-3's order.
    internal static func apply(to entries: inout [Entry]) {
        let every = entries
        for (place, index) in moves(in: entries) {
            entries[place] = every[index]
        }
    }

    /// Which entry goes where.
    ///
    /// - Parameter entries: The entries, in the rest of REQ-IDX-3's order.
    /// - Returns: The place of the entry that goes into each place of a spelling with an example;
    ///   the others stay.
    internal static func moves(in entries: [Entry]) -> [Int: Int] {
        var moves: [Int: Int] = [:]
        var groups: [String: [Int]] = [:]
        for index in entries.indices {
            groups[SpellingKeys.searchKey(entries[index].spelling), default: []].append(index)
        }
        for group in groups.values where group.contains(where: { isExample(entries[$0]) }) {
            let forms = group.flatMap { entries[$0].pronunciations.compactMap(\.americanIPA) }
            let keys = SameSoundKey.readingKeys(of: forms)
            let cards = Dictionary(grouping: group) { index in
                entries[index].pronunciations.lazy.compactMap(\.americanIPA).first
                    .flatMap { keys[$0] }
            }
            for (key, places) in cards where key != nil {
                for (place, index) in zip(places, ordered(places, of: entries)) {
                    moves[place] = index
                }
            }
        }
        return moves
    }

    /// The entries of one card, the plain ones that follow an example put before the first.
    ///
    /// - Parameters:
    ///   - places: The places of the card's entries.
    ///   - entries: The entries.
    /// - Returns: The places in order.
    private static func ordered(_ places: [Int], of entries: [Entry]) -> [Int] {
        guard let first = places.firstIndex(where: { isExample(entries[$0]) }) else {
            return places
        }
        let rest = places[first...]
        return places[..<first] + rest.filter { isGeneral(entries[$0]) }
            + rest.filter { !isGeneral(entries[$0]) }
    }
}
