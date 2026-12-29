import PronounceKit

/// The merge of names that nothing else touches (D-494).
extension Merger {
    /// The same merge for some of the added names alone: without the drop list, whose rows must
    /// each find what they name, and without the answers of the category pass and the review,
    /// which are about other spellings.
    ///
    /// - Parameter spellings: The names.
    /// - Returns: The merge.
    internal func forNames(_ spellings: [String]) -> Self {
        var merger = Self(
            names: names, wordRanks: wordRanks, personalNames: [], nameOrigins: nameOrigins)
        merger.reconstructedNames = reconstructedNames
        merger.reviewed.worldNames = AddedNames(spellings: spellings)
        merger.reviewed.unreviewedKeys = Set(spellings.map(SpellingKeys.searchKey))
        merger.struckOut = struckOut
        return merger
    }

    /// Whether a record is the AI's answer for a name from around the world that Wiktionary only
    /// reconstructs, such as the Proto-Germanic *Agiþewaz*: it was asked when the importer took it
    /// for a name of a living language, and nobody ever wrote it (D-521).
    ///
    /// - Parameter sourced: The record with its source.
    /// - Returns: False for an answer of another list, and for a name that a United States list
    ///   has, such as the surname *Wider*.
    internal func isUnwritten(_ sourced: SourcedRecord) -> Bool {
        reconstructedNames.contains(ExactText(sourced.record.spelling))
            && reviewed.worldNames.contains(sourced.record, source: sourced.source)
            && names.ranks(of: sourced.record.spelling) == nil
    }

    /// The figures of the entries' search keys, by which the category pass and the review order
    /// their questions (REQ-IDX-2).
    ///
    /// - Parameter drafts: The entries.
    /// - Returns: The figures, without those of the well-known people of the direct calls, whose
    ///   letters another spelling may have (D-526).
    internal func figures(of drafts: [EntryDraft]) -> [String: Int] {
        Popularity.figures(
            of: drafts.filter { !evidence.isKnownPerson($0.entry) },
            names: names,
            wordRanks: wordRanks
        )
    }
}
