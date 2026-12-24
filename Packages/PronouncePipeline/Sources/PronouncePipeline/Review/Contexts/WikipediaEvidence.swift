import Foundation
import PronounceKit

/// What Wikipedia answered about titles: the pages, and which title leads to which (REQ-REV-8).
internal struct WikipediaEvidence {
    /// How many times a title may lead to another: once as the API writes it, and once or twice
    /// through a redirect.
    private static let mostMoves = 3

    /// The characters no title has; the API would read some of them as its own marks.
    private static let forbidden: Set<Character> = [
        "|", "#", "<", ">", "[", "]", "{", "}", "\n", "\t", "_",
    ]

    /// The pages by title; a page asked for twice is the one read last.
    private var pages: [String: WikipediaPage] = [:]

    /// The pages of a batch whose answers go on, by title; empty between batches.
    private var parts: [String: WikipediaPage] = [:]

    /// Where each title leads that is no page's own.
    private var moves: [String: String] = [:]

    /// The titles of the pages of several meanings, in code-point order.
    internal var pagesOfMeanings: [String] {
        let titles = pages.values.filter(\.isDisambiguation).map(\.title)
        return titles.sorted { $0.precedesInCodePoints($1) }
    }

    /// The title Wikipedia would give an article on a spelling: a title always begins with a
    /// capital.
    ///
    /// - Parameter spelling: The spelling.
    /// - Returns: The title, or nil when no title can be so.
    internal static func title(of spelling: String) -> String? {
        guard let first = spelling.first, !spelling.contains(where: forbidden.contains) else {
            return nil
        }
        return first.uppercased() + spelling.dropFirst()
    }

    /// Reads the pinned snapshots, one after another.
    ///
    /// - Parameters:
    ///   - root: The repository's folder.
    ///   - manifest: The manifest.
    /// - Returns: What they say; nothing when the manifest has no snapshot yet.
    /// - Throws: `PipelineError` when a listed snapshot is missing, is not the pinned one, or
    ///   cannot be read.
    internal static func read(root: URL, manifest: Manifest) throws(PipelineError) -> Self {
        var evidence = Self()
        let code = PipelineConstants.wikipediaEvidence.rawValue
        for file in manifest.sources.first(where: { $0.code == code })?.files ?? [] {
            let found = try RawFile.checked(file, of: code, root: root)
            let stream = GzipLineStream(url: found.url, path: found.path)
            try stream.forEachLine { line throws(PipelineError) in
                try evidence.read(line)
            }
        }
        return evidence
    }

    /// Reads answers of the API, one a line.
    ///
    /// - Parameter lines: The answers.
    /// - Throws: `PipelineError.unreadableFile` for a line that is no answer.
    internal mutating func read(_ lines: Data) throws(PipelineError) {
        for line in lines.split(separator: UInt8(ascii: "\n")) {
            guard let answer = try? JSONDecoder().decode(WikipediaAnswer.self, from: line) else {
                throw .unreadableFile(
                    file: PipelineConstants.wikipediaEvidence.rawValue,
                    reason: "a line is no answer of Wikipedia's API")
            }
            for move in answer.query.moves {
                moves[move.from] = move.target
            }
            // A batch that goes on names its pages in every answer, some without their text, and
            // some without their properties.
            for part in answer.query.pages {
                let page = parts[part.title]?.joined(with: part) ?? part
                if answer.isContinued || parts[part.title] != nil {
                    parts[part.title] = page
                }
                if !page.revisions.isEmpty || pages[page.title]?.revisions.isEmpty != false {
                    pages[page.title] = page
                }
            }
            if !answer.isContinued {
                parts = [:]
            }
        }
    }

    /// Whether a title was asked about, whatever the answer.
    ///
    /// - Parameter title: The title.
    /// - Returns: True when it was.
    internal func isKnown(_ title: String) -> Bool {
        pages[title] != nil || moves[title] != nil
    }

    /// The page a title leads to.
    ///
    /// - Parameter title: The title.
    /// - Returns: The page, or nil when there is none.
    internal func page(_ title: String) -> WikipediaPage? {
        var name = title
        for _ in 0..<Self.mostMoves {
            guard let next = moves[name], next != name else {
                break
            }
            name = next
        }
        return pages[name].flatMap { $0.revisions.isEmpty ? nil : $0 }
    }
}
