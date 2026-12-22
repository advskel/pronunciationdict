import Foundation

/// The order the lookup shows the entries of one search key in (REQ-FLOW-4, D-277), shared by the
/// app and by the merge, which leaves out only what the lookup answers (REQ-MRG-11).
public enum EntryOrder {
    /// The places of entries as the lookup shows them for a text: those spelled exactly as the
    /// text, capitals included; then those spelled so ignoring case; then the rest; each group
    /// in the order given.
    ///
    /// So *start* shows start before START, and START typed in capitals shows START first.
    ///
    /// - Parameters:
    ///   - entries: The entries, in `sort` order.
    ///   - text: The text the spellings are compared with; spaces at its ends do not count.
    /// - Returns: The entries' places, from 0, in the lookup's order.
    public static func places(of entries: [Entry], typed text: String) -> [Int] {
        let typed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        // D-277: capitals included first, so a capitals-only entry does not hide the plain word.
        let exact = entries.indices.filter { entries[$0].spelling == typed }
        let asTyped = entries.indices.filter { index in
            let spelling = entries[index].spelling
            return spelling != typed && SpellingKeys.sameIgnoringCase(spelling, typed)
        }
        let first = Set(exact + asTyped)
        return exact + asTyped + entries.indices.filter { !first.contains($0) }
    }
}
