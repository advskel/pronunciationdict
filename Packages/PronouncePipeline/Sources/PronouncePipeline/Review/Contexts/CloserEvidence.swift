import PronounceKit

/// The second round of evidence, about the descriptions the first left open (REQ-REV-8, D-449):
/// which pages to ask Wikipedia for, and the longer pieces that `contexts` is asked with again.
internal struct CloserEvidence {
    /// The start of the title of the article that lists a series' characters, and its end.
    private static let charactersTitle = (start: "List of ", end: " characters")

    /// The end of the title of a page of several meanings, when an article has the plain title.
    private static let meaningsEnd = " (disambiguation)"

    /// What the first round reads.
    internal let evidence: DescriptionEvidence

    /// What Wikipedia answered.
    private var wikipedia: WikipediaEvidence { evidence.wikipedia }

    /// The title of the page of several meanings beside an article.
    ///
    /// - Parameter spelling: The spelling.
    /// - Returns: The title, or nil when no title can be so.
    private static func meaningsTitle(of spelling: String) -> String? {
        WikipediaEvidence.title(of: spelling).map { $0 + meaningsEnd }
    }

    /// The title of the article that lists the characters of an entry's series.
    ///
    /// - Parameter entry: The entry.
    /// - Returns: The title, or nil for an entry that is not fictional.
    private static func charactersTitle(of entry: DescribedEntry) -> String? {
        guard entry.kind == .fiction, !entry.context.isEmpty else {
            return nil
        }
        return WikipediaEvidence.title(of: entry.context)
            .map { charactersTitle.start + $0 + charactersTitle.end }
    }

    /// The articles to ask for whole: that of each spelling, of its series, and of the series'
    /// characters.
    ///
    /// - Parameter entries: The entries left open.
    /// - Returns: The titles, each once.
    internal func wholeTitles(for entries: [DescribedEntry]) -> [String] {
        var seen: Set<String> = []
        return entries.flatMap { entry in
            [entry.spelling, entry.kind == .fiction ? entry.context : ""]
                .compactMap { WikipediaEvidence.title(of: $0).flatMap(wikipedia.page) }
                .filter { !$0.isDisambiguation }
                .map(\.title) + [Self.charactersTitle(of: entry)].compactMap(\.self)
        }
        .filter { seen.insert($0).inserted }
    }

    /// The pages of several meanings that stand beside an article with the plain title.
    ///
    /// - Parameter entries: The entries left open.
    /// - Returns: The titles, each once.
    internal func meaningsTitles(for entries: [DescribedEntry]) -> [String] {
        var seen: Set<String> = []
        return
            entries
            .filter { entry in
                WikipediaEvidence.title(of: entry.spelling).flatMap(wikipedia.page)?
                    .isDisambiguation == false
            }
            .compactMap { Self.meaningsTitle(of: $0.spelling) }
            .filter { !wikipedia.isKnown($0) && seen.insert($0).inserted }
    }

    /// The articles that the lines nearest to each description name.
    ///
    /// - Parameter entries: The entries left open.
    /// - Returns: The titles not known yet, each once.
    internal func namedTitles(for entries: [DescribedEntry]) -> [String] {
        var seen: Set<String> = []
        return entries.flatMap { named(by: $0)?.meanings.compactMap(\.title) ?? [] }
            .filter { !wikipedia.isKnown($0) && seen.insert($0).inserted }
    }

    /// The lines nearest to an entry's description on the page of its spelling's meanings.
    ///
    /// - Parameter entry: The entry.
    /// - Returns: The page and its lines, the nearest first, none that shares no word with the
    ///   description; nil when there is no such page.
    private func named(by entry: DescribedEntry)
        -> (page: WikipediaPage, meanings: [WikipediaMeaning])?
    {
        let titles = [
            WikipediaEvidence.title(of: entry.spelling), Self.meaningsTitle(of: entry.spelling),
        ]
        let pages = titles.compactMap { $0.flatMap(wikipedia.page) }.filter(\.isDisambiguation)
        guard let page = pages.first else {
            return nil
        }
        let lines = page.meanings
        let nearest = DescriptionEvidence.nearest(
            lines.map(\.text),
            to: ContentWords.about(entry),
            most: PipelineConstants.evidenceNearMeanings
        )
        return (page, nearest.map { lines[$0] })
    }

    /// The pieces of evidence about an entry the first round left open: the articles its best
    /// meanings name, that of its spelling with the passages nearest to the description,
    /// Wiktionary's definitions, and what the articles of its series say of it.
    ///
    /// - Parameter entry: The entry.
    /// - Returns: The pieces.
    internal func pieces(for entry: DescribedEntry) -> [EvidencePiece] {
        let words = ContentWords.about(entry)
        let page = WikipediaEvidence.title(of: entry.spelling).flatMap(wikipedia.page)
        var pieces: [EvidencePiece] = []
        let named = named(by: entry)
        for meaning in named?.meanings ?? [] {
            if let article = meaning.title.flatMap(wikipedia.page), !article.isDisambiguation {
                pieces += about(article, words: words, naming: nil)
            } else {
                pieces.append(
                    EvidencePiece(
                        text: "Wikipedia, \(entry.spelling) may be: "
                            + EvidencePiece.cut(
                                meaning.text, to: PipelineConstants.closerPassageLength),
                        // REQ-REV-9: the link is the page the line was read on, which is not
                        // always the one with the plain title.
                        link: EvidencePiece.link(
                            to: named?.page.title ?? entry.spelling,
                            on: PipelineConstants.wikipediaLink)
                    ))
            }
        }
        if let page, !page.isDisambiguation {
            pieces += about(page, words: words, naming: nil)
        }
        pieces += evidence.definitions(of: entry.spelling, near: words)
        let series = [WikipediaEvidence.title(of: entry.context), Self.charactersTitle(of: entry)]
            .compactMap { $0.flatMap(wikipedia.page) }
        for article in series where !article.isDisambiguation && article.title != page?.title {
            pieces += passages(
                of: article,
                words: words.union(ContentWords.of(entry.spelling)),
                naming: entry.spelling)
        }
        var seen: Set<EvidencePiece> = []
        return DescriptionEvidence.fitting(
            pieces.filter { seen.insert($0).inserted },
            within: PipelineConstants.closerLineLength)
    }

    /// What an article says: its start, then the passages nearest to a description.
    ///
    /// - Parameters:
    ///   - page: The article.
    ///   - words: The words of the description.
    ///   - name: What the passages must name; nil when anything may be.
    /// - Returns: The pieces.
    private func about(_ page: WikipediaPage, words: Set<String>, naming name: String?)
        -> [EvidencePiece]
    {
        [
            evidence.article(
                page, length: PipelineConstants.closerStartLength, hidesShortDescription: false)
        ] + passages(of: page, words: words, naming: name)
    }

    /// The passages of an article nearest to a description.
    ///
    /// - Parameters:
    ///   - page: The article.
    ///   - words: The words of the description.
    ///   - name: What they must name; nil when anything may be.
    /// - Returns: The pieces.
    private func passages(of page: WikipediaPage, words: Set<String>, naming name: String?)
        -> [EvidencePiece]
    {
        page.passages(about: words, naming: name, most: PipelineConstants.closerPassages)
            .map { text in
                EvidencePiece(
                    text: "Wikipedia, \(page.title), further on: \(text)",
                    link: EvidencePiece.link(to: page.title, on: PipelineConstants.wikipediaLink)
                )
            }
    }
}
