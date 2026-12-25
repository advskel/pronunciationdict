import PronounceKit

/// One record as the merge places it: its spelling, its source, and its pronunciations.
internal struct RecordUnits: Sendable {
    /// The record's spelling.
    internal let spelling: String

    /// The record's source.
    internal let source: SourceCode

    /// The source's profile.
    internal let profile: SourceProfile

    /// Each of the record's pronunciations, in order.
    internal let units: [MergeUnit]

    /// Its American pronunciations, which REQ-MRG-2's test compares with another record's.
    ///
    /// Original-language pronunciations are left out: only American ones are compared when a
    /// spelling is set apart (D-207, D-227).
    internal var americanSounds: Set<PronunciationIdentity> {
        Set(units.filter(\.pronunciation.language.isAmericanEnglish).map(\.identity))
    }

    /// The same as an answer of `world-names`, which adds a name and changes nothing (D-470).
    ///
    /// - Returns: The record.
    internal func addingName() -> Self {
        Self(
            spelling: spelling,
            source: source,
            profile: profile,
            units: units.map { given in
                var unit = given
                unit.isAddedName = true
                return unit
            }
        )
    }
}
