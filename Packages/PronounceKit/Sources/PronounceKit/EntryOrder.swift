import Foundation

/// The order the lookup shows the entries of one search key in (REQ-FLOW-4, D-277), shared by the
/// app and by the merge, which leaves out only what the lookup answers (REQ-MRG-11).
public enum EntryOrder {
    /// The places of entries as the lookup shows them for a text: those spelled so ignoring case,
    /// then the rest, each group in the order given.
    ///
    /// Of the first group, a text with a capital shows those spelled exactly so first: START shows
    /// START before start. A text in small letters says nothing of capitals, since the search
    /// field sets none (REQ-UI-5), so the kinds keep their order, what most people mean first, and
    /// those spelled exactly so come first in their kind: *maria* shows the name Maria before
    /// the word maria, and *start* the word start before START (D-429).
    ///
    /// - Parameters:
    ///   - entries: The entries, in `sort` order.
    ///   - text: The text the spellings are compared with; spaces at its ends do not count.
    /// - Returns: The entries' places, from 0, in the lookup's order.
    public static func places(of entries: [Entry], typed text: String) -> [Int] {
        let typed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let asTyped = entries.indices.filter { index in
            SpellingKeys.sameIgnoringCase(entries[index].spelling, typed)
        }
        let isExact = { (index: Int) in entries[index].spelling == typed }
        var first: [Int] = []
        if typed == typed.lowercased() {
            var kinds: [EntryKind] = []
            for index in asTyped where !kinds.contains(entries[index].kind) {
                kinds.append(entries[index].kind)
            }
            for kind in kinds {
                let ofKind = asTyped.filter { entries[$0].kind == kind }
                first += ofKind.filter(isExact) + ofKind.filter { !isExact($0) }
            }
        } else {
            // D-277: capitals included first, so START in capitals does not begin with start.
            first = asTyped.filter(isExact) + asTyped.filter { !isExact($0) }
        }
        let placed = Set(first)
        return first + entries.indices.filter { !placed.contains($0) }
    }
}
