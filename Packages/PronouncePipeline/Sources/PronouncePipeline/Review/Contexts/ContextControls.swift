import PronounceKit

/// The hidden lines of the list `contexts`, whose answer is certain (REQ-REV-11).
///
/// Half are descriptions Wikipedia itself gives, without that description in the evidence, all of
/// whose words stand in the article's start. Half are descriptions planted on another entry of the
/// same kind, which share no word with its evidence, while its own are all there, so that the
/// evidence is about the right thing.
internal struct ContextControls {
    /// The fewest words of a description by which it can be told from another.
    private static let fewestWords = 2

    /// What makes the evidence.
    internal let evidence: DescriptionEvidence

    /// Whether a description has enough words of its own.
    ///
    /// - Parameter entry: The entry.
    /// - Returns: True when it does.
    private static func isTelling(_ entry: DescribedEntry) -> Bool {
        ContentWords.of(entry.detail).subtracting(ContentWords.of(entry.spelling)).count
            >= fewestWords
    }

    /// The words of the evidence.
    ///
    /// - Parameter pieces: The evidence.
    /// - Returns: The words.
    private static func words(of pieces: [EvidencePiece]) -> Set<String> {
        ContentWords.of(pieces.map(\.text).joined(separator: " "))
    }

    /// The lines.
    ///
    /// - Parameter entries: The described entries, in the dictionary's order.
    /// - Returns: At most `contextControls` lines of each sort.
    internal func lines(from entries: [DescribedEntry]) -> [ContextLine] {
        var seed = ChunkSeed(text: ReviewList.contexts.controlsPath)
        let most = PipelineConstants.contextControls
        var sourced: [ContextLine] = []
        for entry in DescribedEntry.sourced(among: entries).shuffled(using: &seed)
        where sourced.count < most {
            sourced += sourcedLine(entry).map { [$0] } ?? []
        }
        let checked = entries.filter { $0.isFromAI && Self.isTelling($0) }.shuffled(using: &seed)
        let byKind = Dictionary(grouping: checked, by: \.kind)
        var planted: [ContextLine] = []
        for entry in checked where planted.count < most {
            let others = (byKind[entry.kind] ?? []).shuffled(using: &seed)
            planted += plantedLine(entry, from: others).map { [$0] } ?? []
        }
        return sourced + planted
    }

    /// The line of an entry with the description Wikipedia gives it.
    ///
    /// - Parameter entry: The entry.
    /// - Returns: The line, or nil when the answer is not certain.
    private func sourcedLine(_ entry: DescribedEntry) -> ContextLine? {
        guard Self.isTelling(entry),
            let page = evidence.wikipedia.page(entry.spelling), page.title == entry.spelling,
            !page.isDisambiguation,
            page.shortDescription.flatMap(WikipediaText.description) == entry.detail,
            let article = evidence.pieces(for: entry, hidesShortDescription: true).first,
            !article.text.lowercased().contains(entry.detail.lowercased()),
            ContentWords.of(entry.detail).isSubset(of: ContentWords.of(article.text))
        else {
            return nil
        }
        // Without the context, which is the article's title and stands on no line really asked;
        // a fictional thing's is its series.
        return ContextLine(
            question: DescriptionQuestion(
                entry, description: entry.detail, hidesContext: entry.kind != .fiction),
            evidence: evidence.pieces(for: entry, hidesShortDescription: true),
            control: .sourced
        )
    }

    /// The line of an entry with the description of another.
    ///
    /// - Parameters:
    ///   - entry: The entry.
    ///   - others: The entries of its kind, in the order they are tried.
    /// - Returns: The line, or nil when the answer is not certain.
    private func plantedLine(_ entry: DescribedEntry, from others: [DescribedEntry])
        -> ContextLine?
    {
        let pieces = evidence.pieces(for: entry, hidesShortDescription: false)
        let known = Self.words(of: pieces)
        let own = known.union(ContentWords.of(entry.spelling))
        guard ContentWords.of(entry.detail).isSubset(of: known),
            let other = others.first(where: { own.isDisjoint(with: ContentWords.of($0.detail)) })
        else {
            return nil
        }
        return ContextLine(
            question: DescriptionQuestion(
                entry, description: other.detail, hidesContext: false),
            evidence: pieces,
            control: .planted
        )
    }
}
