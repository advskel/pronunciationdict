import Foundation

/// One numbered piece of the evidence about a description: what a source says, and where
/// (REQ-REV-8, REQ-REV-9).
internal struct EvidencePiece: Codable, Hashable, Sendable {
    /// The mark that separates the cells of a line, and what stands in its place in a text.
    private static let bar = "|"

    /// What stands for a bar in a text.
    private static let slash = "/"

    /// What ends a text that was cut.
    private static let ellipsis = "…"

    /// What the source says, in one line.
    internal let text: String

    /// The page it says it on.
    internal let link: String

    /// A text cut at a word to a length, on one line and without a bar, which separates a line's
    /// cells.
    ///
    /// - Parameters:
    ///   - text: The text.
    ///   - length: The most characters, the mark of the cut not counted.
    /// - Returns: The text.
    internal static func cut(_ text: String, to length: Int) -> String {
        let plain = SnapshotText.plain(text.replacing(bar, with: slash))
        guard plain.count > length else {
            return plain
        }
        let start = plain.prefix(length)
        let end = start.lastIndex(of: " ") ?? start.endIndex
        return start[..<end] + ellipsis
    }

    /// The part of a long text where the words looked for stand: from the start of the sentence
    /// with the first of them, when the text is too long to be given whole.
    ///
    /// - Parameters:
    ///   - text: The text.
    ///   - words: The words, by their first letters.
    /// - Returns: The part, cut to `closerPassageLength`.
    internal static func window(of text: String, on words: Set<String>) -> String {
        let most = PipelineConstants.closerPassageLength
        guard text.count > most else {
            return cut(text, to: most)
        }
        let sentences = text.split(separator: ". ")
        let first = sentences.firstIndex { !ContentWords.of(String($0)).isDisjoint(with: words) }
        return cut(sentences[(first ?? 0)...].joined(separator: ". "), to: most)
    }

    /// The address of a page of a wiki.
    ///
    /// - Parameters:
    ///   - title: The page's title.
    ///   - site: The start of the wiki's addresses.
    /// - Returns: The address.
    internal static func link(to title: String, on site: String) -> String {
        let path = title.replacing(" ", with: "_")
        return site
            + (path.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? path)
    }
}
