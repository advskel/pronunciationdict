import PronounceKit

/// An entry with a description, as the check of the descriptions sees it (REQ-REV-8, REQ-REV-9).
internal struct DescribedEntry: Hashable, Sendable {
    /// The spelling.
    internal let spelling: String

    /// The kind.
    internal let kind: EntryKind

    /// The context; empty for most.
    internal let context: String

    /// The description.
    internal let detail: String

    /// Whether the AI wrote the description, so that it is to be checked.
    internal let isFromAI: Bool

    /// Whether Wikipedia's article titled with the spelling is one of its sources.
    internal let isArticle: Bool

    /// The popularity of the spelling.
    internal let popularity: Int

    /// Takes what the check needs of an entry; nil for one without a description, for a person,
    /// whom the AI never describes (D-406), and for a word or a name that a source describes: of
    /// these only what the review wrote is checked (REQ-REV-12).
    ///
    /// - Parameters:
    ///   - entry: The entry.
    ///   - popularity: The popularity of its spelling.
    internal init?(_ entry: Entry, popularity: Int) {
        guard let text = entry.detail, entry.kind != .person,
            entry.isDetailFromAI || (entry.kind != .word && entry.kind != .name)
        else {
            return nil
        }
        spelling = entry.spelling
        kind = entry.kind
        context = entry.context
        detail = text
        isFromAI = entry.isDetailFromAI
        isArticle = entry.pronunciations.contains { pronunciation in
            pronunciation.references.contains { reference in
                reference.source == .wikipedia && reference.text == entry.spelling
            }
        }
        self.popularity = popularity
    }

    /// The entries Wikipedia itself describes whose articles are asked for, for the hidden lines
    /// that must be answered `yes` (REQ-REV-11): some of each kind, picked by a fixed seed.
    ///
    /// - Parameter described: The described entries, in the dictionary's order.
    /// - Returns: The entries, in that order.
    internal static func sourced(among described: [Self]) -> [Self] {
        var seed = ChunkSeed(text: PipelineConstants.wikipediaEvidence.rawValue)
        let pool = described.filter { !$0.isFromAI && $0.isArticle }.shuffled(using: &seed)
        var picked: Set<Self> = []
        for each in EntryKind.allCases {
            let ofKind = pool.filter { $0.kind == each }
            picked.formUnion(ofKind.prefix(PipelineConstants.evidenceControlTitles))
        }
        return described.filter(picked.contains)
    }
}
