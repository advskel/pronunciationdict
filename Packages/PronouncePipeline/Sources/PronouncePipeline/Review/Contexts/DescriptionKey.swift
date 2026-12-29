import PronounceKit

/// What an answer about a description is about: the entry and its exact description, so that an
/// answer never counts for a description that has changed (REQ-REV-9, REQ-REV-12).
///
/// The spelling's capitals do not count: the answer about the web browser *firefox* is about the
/// same browser once the review has written it *Firefox* (D-455).
internal struct DescriptionKey: Hashable, Sendable {
    /// The spelling in small letters, the kind's code, the context, and the description, as exact
    /// text.
    private let texts: [ExactText]

    /// The key of the same description of the plain spelling: the merge gives a word its accent
    /// after the answers are applied, and the dictionary has *café* for the *cafe* of an answer
    /// (D-508).
    internal var withoutAccents: Self {
        Self(
            texts: texts.prefix(1).map { ExactText(SpellingKeys.withoutAccents($0.text)) }
                + texts.dropFirst())
    }

    /// Makes a key of its texts.
    ///
    /// - Parameter texts: The texts.
    private init(texts: [ExactText]) {
        self.texts = texts
    }

    /// Makes the key of an entry's description.
    ///
    /// - Parameters:
    ///   - spelling: The spelling.
    ///   - kind: The kind's code.
    ///   - context: The context.
    ///   - description: The description.
    internal init(spelling: String, kind: String, context: String, description: String) {
        texts = [spelling.lowercased(), kind, context, description].map(ExactText.init)
    }

    /// Makes the key of a described entry.
    ///
    /// - Parameter entry: The entry.
    internal init(_ entry: DescribedEntry) {
        self.init(
            spelling: entry.spelling,
            kind: entry.kind.code,
            context: entry.context,
            description: entry.detail
        )
    }
}
