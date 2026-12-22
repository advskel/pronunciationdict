import PronounceKit

@testable import PronounceFlow

/// Entries said alike or apart, and their cards, for the tests of one card for each sound
/// (REQ-UI-9, D-396).
extension TestEntries {
    /// An entry without a context or a detail; see `said(_:_:_:_:detail:)`.
    ///
    /// - Parameters:
    ///   - spelling: The spelling.
    ///   - kind: The kind.
    ///   - ipas: The pronunciations' IPA.
    /// - Returns: The entry.
    /// - Throws: `EntryError` if it breaks a rule.
    internal static func said(_ spelling: String, _ kind: EntryKind, _ ipas: [String]) throws
        -> Entry
    {
        try said(spelling, kind, ipas, "", detail: nil)
    }

    /// An entry without a detail; see `said(_:_:_:_:detail:)`.
    ///
    /// - Parameters:
    ///   - spelling: The spelling.
    ///   - kind: The kind.
    ///   - ipas: The pronunciations' IPA.
    ///   - context: The context.
    /// - Returns: The entry.
    /// - Throws: `EntryError` if it breaks a rule.
    internal static func said(
        _ spelling: String, _ kind: EntryKind, _ ipas: [String], _ context: String
    ) throws -> Entry {
        try said(spelling, kind, ipas, context, detail: nil)
    }

    /// An entry whose pronunciations are all from Wikipedia and labeled as the merge labels them:
    /// the first `common`, the others `also`.
    ///
    /// - Parameters:
    ///   - spelling: The spelling.
    ///   - kind: The kind.
    ///   - ipas: The pronunciations' IPA.
    ///   - context: The context.
    ///   - detail: The detail, if any.
    /// - Returns: The entry.
    /// - Throws: `EntryError` if it breaks a rule.
    internal static func said(
        _ spelling: String,
        _ kind: EntryKind,
        _ ipas: [String],
        _ context: String,
        detail: String?
    ) throws -> Entry {
        let pronunciations = try ipas.enumerated().map { index, ipa in
            try american(ipa, ["wikipedia"], label: index == 0 ? .common : .also, note: nil)
        }
        return try entry(spelling, kind, pronunciations, context: context, detail: detail)
    }

    /// The cards of entries for a query none of them is spelled as.
    ///
    /// - Parameter entries: The entries, in `sort` order.
    /// - Returns: The cards.
    internal static func cards(_ entries: [Entry]) -> [EntryCard] {
        cards(entries, typed: "")
    }

    /// The cards of entries.
    ///
    /// - Parameters:
    ///   - entries: The entries, in `sort` order.
    ///   - text: What was typed.
    /// - Returns: The cards.
    internal static func cards(_ entries: [Entry], typed text: String) -> [EntryCard] {
        CardBuilder(sources: sources).cards(for: entries, typed: text)
    }
}
