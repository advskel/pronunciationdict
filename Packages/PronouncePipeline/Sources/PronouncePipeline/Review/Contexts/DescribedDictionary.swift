import Foundation
import PronounceKit
import PronounceStore

/// What `fetch evidence` and `review-evidence` read of the built dictionary: the entries with a
/// description, and the words split by their senses (REQ-REV-8, REQ-REV-13).
internal struct DescribedDictionary: Sendable {
    /// The entries with a description, in the dictionary's order.
    internal let entries: [DescribedEntry]

    /// The words split by their senses, each once, in the dictionary's order.
    internal let splitWords: [String]

    /// Reads the built dictionary.
    ///
    /// - Parameter root: The repository's folder.
    /// - Returns: What it describes.
    /// - Throws: `PipelineError.unreadableFile` when it cannot be read.
    internal static func read(root: URL) async throws(PipelineError) -> Self {
        let url = root.appendingPathComponent(PipelineConstants.dictionaryPath)
        do {
            let reader = try DictionaryReader(url: url)
            let rows = try await reader.searchKeys()
            let popularity = Dictionary(uniqueKeysWithValues: rows.map { ($0.key, $0.popularity) })
            let found = try await reader.describedEntries()
            var seen: Set<ExactText> = []
            return Self(
                entries: found.compactMap { entry in
                    DescribedEntry(
                        entry, popularity: popularity[SpellingKeys.searchKey(entry.spelling)] ?? 1)
                },
                splitWords: found.filter { entry in
                    !entry.sense.isEmpty && seen.insert(ExactText(entry.spelling)).inserted
                }
                .map(\.spelling)
            )
        } catch {
            throw .unreadableFile(file: PipelineConstants.dictionaryPath, reason: "\(error)")
        }
    }

    /// The titles to ask Wikipedia about, each once: the spelling of every entry the AI described,
    /// then their contexts, which are the names of series, then the articles for the hidden lines.
    ///
    /// - Parameter known: What the pinned snapshots already answer.
    /// - Returns: The titles.
    internal func titles(besides known: WikipediaEvidence) -> [String] {
        let checked = entries.filter(\.isFromAI)
        var seen: Set<String> = []
        return
            (checked.map(\.spelling) + checked.map(\.context)
            + DescribedEntry.sourced(among: entries).map(\.spelling))
            .compactMap(WikipediaEvidence.title)
            .filter { !known.isKnown($0) && seen.insert($0).inserted }
    }
}
