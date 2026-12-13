/// A spelling in a context: one thing the spelling can name (REQ-ENT-1).
///
/// Every step of the lookup returns entries in this one model (REQ-FLOW-8).
public struct Entry: Sendable, Hashable {
    /// The spelling as displayed.
    public let spelling: String

    /// What sort of thing the entry is (P-ENT-1).
    public let kind: EntryKind

    /// What the entry refers to (P-ENT-5); empty for a `word` or `name` (REQ-ENT-2).
    public let context: String

    /// One line shown under the context, if any.
    public let detail: String?

    /// The pronunciations, in display order, at least one (REQ-ENT-3).
    public let pronunciations: [Pronunciation]

    /// Makes an entry, checking the rules of `04` §1.
    ///
    /// - Parameters:
    ///   - spelling: The spelling.
    ///   - kind: The kind.
    ///   - pronunciations: The pronunciations in display order.
    ///   - context: The context, empty for a `word` or `name`.
    ///   - detail: The detail, if any.
    /// - Throws: `EntryError` for a context that does not fit the kind (REQ-ENT-2) or no
    ///   pronunciation (REQ-ENT-3).
    public init(
        spelling: String,
        kind: EntryKind,
        pronunciations: [Pronunciation],
        context: String = "",
        detail: String? = nil
    ) throws(EntryError) {
        try Self.check(context: context, kind: kind)
        guard !pronunciations.isEmpty else {
            throw .noPronunciations
        }
        self.spelling = spelling
        self.kind = kind
        self.context = context
        self.detail = detail
        self.pronunciations = pronunciations
    }

    /// Checks that a context fits its kind: required for a specific kind, empty otherwise
    /// (REQ-ENT-2).
    ///
    /// - Parameters:
    ///   - context: The context.
    ///   - kind: The kind.
    /// - Throws: `EntryError.contextRequired` or `EntryError.contextNotAllowed`.
    internal static func check(context: String, kind: EntryKind) throws(EntryError) {
        if kind.isSpecific, context.isEmpty {
            throw .contextRequired
        }
        if !kind.isSpecific, !context.isEmpty {
            throw .contextNotAllowed
        }
    }
}
