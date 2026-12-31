import PronounceKit

/// What the category step knows of the entries beyond the entries themselves (REQ-CAT-1,
/// REQ-CAT-3, REQ-CAT-7).
internal struct CategoryEvidence: Sendable {
    /// What may say a well-known person of the direct calls.
    private static let sourcesOfPeople: Set<SourceCode> = [
        PipelineConstants.generated, PipelineConstants.override,
    ]

    /// The merge keys of the words Wiktionary has in small letters, which are ordinary words
    /// (REQ-CAT-3).
    internal var ordinaryWords: Set<ExactText> = []

    /// What Wiktionary's pages say of a headword's meanings (REQ-REV-1, REQ-REV-2).
    internal var headwords = HeadwordMeanings()

    /// What the list of an AI answer says of it, by merge key: the kind, and a description when
    /// the list has one (REQ-CAT-1).
    internal var lists: [ExactText: ListCategory] = [:]

    /// The merge keys of the AI answers made for the list `fiction`, whose `name` entries are
    /// asked about as words are (REQ-CAT-3, REQ-CAT-4).
    internal var fictionAnswers: Set<ExactText> = []

    /// The search keys that only the AI answers for the list `headwords` give, which stay out of
    /// the key list unless the word frequency list has them (REQ-IDX-5, D-446).
    internal var headwordAnswers: Set<String> = []

    /// The merge keys of the well-known people of the direct calls (REQ-GEN-14, D-495).
    internal var knownPeople: Set<ExactText> = []

    /// The one-word fictional names that gain a `fiction` meaning, by merge key (REQ-CAT-7).
    internal var fictionalNames: [ExactText: FictionalName] = [:]

    /// The brands and businesses whose name is a possessive, such as *Wendy's*, by merge key: a
    /// possessive in small letters that names one is that brand (REQ-CAT-1, REQ-MRG-11, D-410).
    internal var possessiveBrands: [ExactText: BrandFact] = [:]

    /// Knows nothing.
    internal init() {
        // Every set starts empty.
    }

    /// Takes in what a build knows.
    ///
    /// - Parameters:
    ///   - ordinaryWords: The merge keys of Wiktionary's small-letter headwords.
    ///   - chunks: The accepted chunks of AI answers.
    ///   - brands: What Wikidata says of each brand, by search key.
    internal init(
        ordinaryWords: Set<ExactText>, chunks: AcceptedChunks, brands: [String: BrandFact]
    ) {
        self.ordinaryWords = ordinaryWords
        headwordAnswers = chunks.keys(answeredOnlyBy: .headwords)
        for brand in brands.values where SpellingKeys.endsInPossessive(brand.name) {
            possessiveBrands[ExactText(SpellingKeys.mergeKey(brand.name))] = brand
        }
        for (name, records) in chunks.chunks {
            for record in records {
                let key = ExactText(SpellingKeys.mergeKey(record.spelling))
                switch name.list {
                case .brands:
                    lists[key] =
                        brands[SpellingKeys.searchKey(record.spelling)]?.category
                        ?? ListCategory(kind: .brand, detail: nil)

                case .drugs:
                    lists[key] = ListCategory(kind: .medicine, detail: nil)

                case .fiction:
                    fictionAnswers.insert(key)

                default:
                    break
                }
            }
        }
    }

    /// Whether an entry is a well-known person of the direct calls whom only the AI answers say,
    /// or the override list, which corrects them (D-495, D-540).
    ///
    /// - Parameter entry: The entry.
    /// - Returns: True when it is.
    internal func isKnownPerson(_ entry: Entry) -> Bool {
        entry.kind == .person
            && entry.pronunciations.allSatisfy { Self.sourcesOfPeople.isSuperset(of: $0.sources) }
            && knownPeople.contains(ExactText(SpellingKeys.mergeKey(entry.spelling)))
    }
}
