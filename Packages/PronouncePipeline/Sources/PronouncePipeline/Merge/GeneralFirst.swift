import PronounceKit

/// Puts what is general before its examples on each card (REQ-IDX-3, D-452): the plain word or name
/// before the people and the characters who have it, the name *Ali* before Muhammad Ali.
///
/// It changes the order only among a spelling's entries that are first said the same, which share a
/// card (REQ-UI-9). So the sound that comes first stays: Patrick Swayze's own ˈsweɪzi before the
/// surname's sweɪz (D-448).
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
        var groups: [String: [Int]] = [:]
        for index in entries.indices {
            groups[SpellingKeys.searchKey(entries[index].spelling), default: []].append(index)
        }
        for group in groups.values where group.contains(where: { isExample(entries[$0]) }) {
            let forms = group.flatMap { entries[$0].pronunciations.compactMap(\.americanIPA) }
            let keys = SameSoundKey.cardKeys(of: forms)
            let cards = Dictionary(grouping: group) { index in
                entries[index].pronunciations.lazy.compactMap(\.americanIPA).first
                    .flatMap { keys[$0] }
            }
            for (key, places) in cards where key != nil {
                let own = ordered(places.map { entries[$0] })
                for (place, entry) in zip(places, own) {
                    entries[place] = entry
                }
            }
        }
    }

    /// The entries of one card, the plain ones that follow an example put before the first.
    ///
    /// - Parameter entries: The entries.
    /// - Returns: The entries in order.
    private static func ordered(_ entries: [Entry]) -> [Entry] {
        guard let first = entries.firstIndex(where: isExample) else {
            return entries
        }
        let rest = entries[first...]
        return entries[..<first] + rest.filter(isGeneral) + rest.filter { !isGeneral($0) }
    }
}
