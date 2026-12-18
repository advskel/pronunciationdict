import PronounceKit

/// What Apple's on-phone model gives for a query, before it is checked (REQ-FB-3, D-263).
public struct AppleModelAnswer: Sendable, Hashable {
    /// The American pronunciation, as the model wrote it.
    public let ipa: String

    /// The kind of thing the query names (P-ENT-1).
    public let kind: EntryKind

    /// The context of a place, person, organization, or topic, as P-ENT-5 gives it; empty for a
    /// word or a name.
    public let context: String

    /// Makes an answer.
    ///
    /// - Parameters:
    ///   - ipa: The pronunciation, as the model wrote it.
    ///   - kind: The kind.
    ///   - context: The context; empty for a word or a name.
    public init(ipa: String, kind: EntryKind, context: String = "") {
        self.ipa = ipa
        self.kind = kind
        self.context = context
    }
}
