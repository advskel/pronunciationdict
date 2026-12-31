/// What `build` imported from every pronunciation source and the override list.
internal struct ImportedSources {
    /// What each source gave, in the manifest's order, the override list last.
    internal let stats: [SourceStats]

    /// Every record with its source.
    internal let records: [SourcedRecord]

    /// The spellings Wiktionary gives as given names or surnames (D-144).
    internal let personalNames: Set<String>

    /// The merge keys of Wiktionary's small-letter headwords (REQ-CAT-3).
    internal let ordinaryWords: Set<ExactText>

    /// The spellings that Wiktionary has only as a misspelling (REQ-MRG-17).
    internal let misspellings: Misspellings

    /// Where the names come from, as Wiktionary's English entries say (D-475).
    internal let nameOrigins: NameOrigins

    /// The names that Wiktionary only reconstructs (D-521).
    internal let reconstructedNames: Set<ExactText>

    /// What Wiktionary's pages say of its headwords' meanings (REQ-REV-1).
    internal let headwords: HeadwordMeanings
}
