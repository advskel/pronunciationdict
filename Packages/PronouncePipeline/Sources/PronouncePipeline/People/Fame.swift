// `log10` comes from Darwin, and the file does not compile without the import. SwiftLint's
// analyzer takes it for an unused one all the same.
internal import Darwin  // swiftlint:disable:this unused_import
import PronounceKit

/// How well known people are, by the number of Wikipedias with an article about them (REQ-IDX-2,
/// P-SRCH-7, D-525).
internal struct Fame: Sendable {
    /// Nobody.
    internal static let empty = Self(articles: [:])

    /// The most Wikipedias of a person that a search key names whole.
    private let articles: [String: Int]

    /// Takes the people's keys.
    ///
    /// - Parameter articles: The number of Wikipedias, by the search key of a name, a label, or an
    ///   article's title.
    internal init(articles: [String: Int]) {
        self.articles = articles
    }

    /// The popularity of a number of Wikipedias: 64 for ten, as any person has, 30 more for ten
    /// times as many, and at most 109, so that no person counts as a common word.
    ///
    /// - Parameter count: The number.
    /// - Returns: The figure.
    internal static func figure(articles count: Int) -> Int {
        let tens =
            Double(max(count, PipelineConstants.knownArticles))
            / Double(PipelineConstants.knownArticles)
        let raw =
            Double(PipelineConstants.specificPopularity)
            + PipelineConstants.famePerDecade * log10(tens)
        return min(PipelineConstants.mostFame, Int(raw.rounded()))
    }

    /// The search key of a name without what parentheses hold: "Joe Frazier (boxer)".
    ///
    /// - Parameter text: The name.
    /// - Returns: The key.
    private static func key(of text: String) -> String {
        SpellingKeys.searchKey(text.contains("(") ? WikidataTable.bare(text) : text)
    }

    /// The number of Wikipedias with an article about the person that an entry is about.
    ///
    /// - Parameter entry: The entry, a `person`.
    /// - Returns: The number, or 0 when it is not known.
    internal func articles(about entry: Entry) -> Int {
        let texts = entry.context.isEmpty ? [entry.spelling] : [entry.context, entry.spelling]
        return texts.compactMap { articles[Self.key(of: $0)] }.first ?? 0
    }

    /// The popularity of one of an entry's search keys, when it is the whole name of a person.
    ///
    /// The surname alone keeps its own: *Einstein*, from the entry of Albert Einstein.
    ///
    /// - Parameters:
    ///   - key: The key.
    ///   - entry: The entry.
    /// - Returns: The figure, or nil for another key.
    internal func figure(of key: EntryKey, from entry: Entry) -> Int? {
        guard entry.kind == .person else {
            return nil
        }
        let isPart =
            key.isFromSpelling && !entry.spelling.contains(" ")
            && !entry.context.isEmpty && Self.key(of: entry.context) != key.key
        guard !isPart, let count = articles[Self.key(of: key.text)] else {
            return nil
        }
        return Self.figure(articles: count)
    }
}
