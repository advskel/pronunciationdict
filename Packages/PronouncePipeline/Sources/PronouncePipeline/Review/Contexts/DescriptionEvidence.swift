/// Joins what Wikipedia and Wiktionary say into the numbered evidence about one description,
/// trimmed to what helps (REQ-REV-8, REQ-REV-9).
internal struct DescriptionEvidence {
    /// Wikipedia's proper noun, which Wiktionary calls "name".
    private static let partNames = [WiktionaryTags.properNoun: "proper noun"]

    /// What Wikipedia answered.
    internal let wikipedia: WikipediaEvidence

    /// Wiktionary's definitions.
    internal let wiktionary: WiktionaryDefinitions

    /// The texts that share the most words with a description.
    ///
    /// - Parameters:
    ///   - texts: The texts.
    ///   - words: The words of the description.
    ///   - most: How many to give at most.
    /// - Returns: Their places, the nearest first; none for a text that shares no word.
    internal static func nearest(_ texts: [String], to words: Set<String>, most: Int) -> [Int] {
        let shared = texts.map { ContentWords.of($0).intersection(words).count }
        return texts.indices.filter { shared[$0] > 0 }
            .sorted { (shared[$1], $0) < (shared[$0], $1) }
            .prefix(most)
            .map(\.self)
    }

    /// The first pieces that a line has room for.
    ///
    /// - Parameters:
    ///   - pieces: The pieces.
    ///   - most: The most characters.
    /// - Returns: The first piece, and each other while the line is not full.
    internal static func fitting(_ pieces: [EvidencePiece], within most: Int) -> [EvidencePiece] {
        var length = 0
        return pieces.filter { piece in
            let isFirst = length == 0
            length += piece.text.count
            return isFirst || length <= most
        }
    }

    /// The pieces of evidence about an entry: the article of its spelling, or the lines of the page
    /// of its meanings; Wiktionary's definitions; and the article of its context.
    ///
    /// - Parameters:
    ///   - entry: The entry.
    ///   - hidesShortDescription: Whether an article's short description is left out, for a hidden
    ///     line whose description it is (REQ-REV-11).
    /// - Returns: The pieces, the first always, and the others while the line is not full.
    internal func pieces(for entry: DescribedEntry, hidesShortDescription: Bool)
        -> [EvidencePiece]
    {
        let words = ContentWords.about(entry)
        let page = WikipediaEvidence.title(of: entry.spelling).flatMap(wikipedia.page)
        var pieces: [EvidencePiece] = []
        if let page {
            pieces +=
                page.isDisambiguation
                ? meanings(of: page, near: words)
                : [
                    article(
                        page,
                        length: PipelineConstants.evidenceArticleLength,
                        hidesShortDescription: hidesShortDescription)
                ]
        }
        pieces += definitions(of: entry.spelling, near: words)
        let series = WikipediaEvidence.title(of: entry.context).flatMap(wikipedia.page)
        if let series, !series.isDisambiguation, series.title != page?.title {
            pieces.append(
                article(
                    series,
                    length: PipelineConstants.evidencePieceLength,
                    hidesShortDescription: hidesShortDescription))
        }
        return Self.fitting(pieces, within: PipelineConstants.evidenceLineLength)
    }

    /// What an article says: its title, its short description, and its start.
    ///
    /// - Parameters:
    ///   - page: The article.
    ///   - length: The most characters of its start.
    ///   - hidesShortDescription: Whether the short description is left out.
    /// - Returns: The piece.
    internal func article(_ page: WikipediaPage, length: Int, hidesShortDescription: Bool)
        -> EvidencePiece
    {
        let short = page.shortDescription.flatMap(WikipediaText.description) ?? ""
        let shown = hidesShortDescription || short.isEmpty ? "" : " (\(short))"
        let named = EvidencePiece.cut("Wikipedia, \(page.title)\(shown)", to: length)
        let opening = EvidencePiece.cut(page.opening, to: length)
        return EvidencePiece(
            text: opening.isEmpty ? named : "\(named): \(opening)",
            link: EvidencePiece.link(to: page.title, on: PipelineConstants.wikipediaLink)
        )
    }

    /// The lines of a page of several meanings: those nearest to the description, then the first
    /// others, which show what else the title names.
    ///
    /// - Parameters:
    ///   - page: The page.
    ///   - words: The words of the description.
    /// - Returns: The pieces.
    private func meanings(of page: WikipediaPage, near words: Set<String>) -> [EvidencePiece] {
        let lines = page.meanings.map { line in
            EvidencePiece.cut(line.text, to: PipelineConstants.evidencePieceLength)
        }
        let near = Self.nearest(lines, to: words, most: PipelineConstants.evidenceNearMeanings)
        let others = lines.indices.filter { !near.contains($0) }
            .prefix(PipelineConstants.evidenceOtherMeanings)
        return (near + others).map { index in
            EvidencePiece(
                text: "Wikipedia, \(page.title) may be: \(lines[index])",
                link: EvidencePiece.link(to: page.title, on: PipelineConstants.wikipediaLink)
            )
        }
    }

    /// Wiktionary's definitions of a word: those nearest to the description, then the first
    /// others.
    ///
    /// - Parameters:
    ///   - spelling: The word.
    ///   - words: The words of the description.
    /// - Returns: The pieces.
    internal func definitions(of spelling: String, near words: Set<String>) -> [EvidencePiece] {
        let all = wiktionary.definitions(of: spelling)
        let most = PipelineConstants.evidenceGlosses
        let near = Self.nearest(all.map(\.gloss), to: words, most: most)
        let others = all.indices.filter { !near.contains($0) }.prefix(most - near.count)
        return (near + others).map { index in
            let part = Self.partNames[all[index].part] ?? all[index].part
            return EvidencePiece(
                text: "Wiktionary, \(part): \(all[index].gloss)",
                link: EvidencePiece.link(
                    to: all[index].word, on: PipelineConstants.wiktionaryLink)
            )
        }
    }
}
