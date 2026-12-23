import Foundation

/// The order the lookup shows the entries of one search key in (REQ-FLOW-4, D-277), shared by the
/// app and by the merge, which leaves out only what the lookup answers (REQ-MRG-11).
public enum EntryOrder {
    /// The places of entries as the lookup shows them for a text: those spelled so ignoring case,
    /// then the rest, each group in the order given.
    ///
    /// Of the first group, a text with a capital shows those spelled exactly so first: START shows
    /// START before start. A text in small letters says nothing of capitals, since the search
    /// field sets none (REQ-UI-5), so the order given holds, what most people mean first: *maria*
    /// shows the name Maria before the word maria, and *start* the word start before START, which
    /// the build puts first (REQ-IDX-3, D-429, D-447).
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
        // D-277: capitals included first, so START in capitals does not begin with start. Small
        // letters say nothing of capitals, so the `sort` order holds.
        let first =
            typed == typed.lowercased()
            ? asTyped : asTyped.filter(isExact) + asTyped.filter { !isExact($0) }
        let placed = Set(first)
        return first + entries.indices.filter { !placed.contains($0) }
    }
}
