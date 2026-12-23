import PronounceKit

/// A description asked about: the entry it stands on and its exact text (REQ-REV-9).
internal struct DescriptionQuestion: Codable, Hashable, Sendable {
    /// What joins a kind and a context in a line.
    private static let contextSeparator = " · "

    /// The spelling.
    internal let spelling: String

    /// The kind's code.
    internal let kind: String

    /// The context; empty for most.
    internal let context: String

    /// The description.
    internal let description: String

    /// The cells every line about it begins with: the spelling, the kind with its context, and the
    /// description.
    internal var cells: [String] {
        let named = context.isEmpty ? kind : kind + Self.contextSeparator + context
        return [spelling, named, description].map { $0.replacing("|", with: "/") }
    }

    /// The question about an entry's own description.
    ///
    /// - Parameter entry: The entry.
    internal init(_ entry: DescribedEntry) {
        self.init(entry, description: entry.detail, hidesContext: false)
    }

    /// The question of a hidden line about an entry (REQ-REV-11).
    ///
    /// - Parameters:
    ///   - entry: The entry.
    ///   - description: The description asked about, which may not be the entry's own.
    ///   - hidesContext: Whether the context is left out.
    internal init(
        _ entry: DescribedEntry, description: String, hidesContext: Bool
    ) {
        spelling = entry.spelling
        kind = entry.kind.code
        context = hidesContext ? "" : entry.context
        self.description = description
    }
}
