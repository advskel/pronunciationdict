import PronounceKit

/// The names from around the world, which are added to what the other sources and answers make of
/// their spellings and change nothing of it (D-470, REQ-IMP-5, REQ-REV-17).
internal struct AddedNames: Sendable, Equatable {
    /// No name.
    internal static let empty = Self(spellings: [])

    /// The spellings that the answers of `world-names` give, in small letters, since an entry gives
    /// a name its capital (D-224).
    private let spellings: Set<ExactText>

    /// Their search keys.
    private let keys: Set<String>

    /// Takes in the spellings.
    ///
    /// - Parameter spellings: The spellings of the answers of `world-names`.
    internal init(spellings: [String]) {
        self.spellings = Set(spellings.map { ExactText($0.lowercased()) })
        keys = Set(spellings.map(SpellingKeys.searchKey))
    }

    /// The same with the spellings that the entries have, one of which may be without the accent of
    /// its answer: *Gonna*, asked as *Gönna* (REQ-MRG-8).
    ///
    /// - Parameter entries: The spellings of the entries that only these answers give.
    /// - Returns: The names.
    internal func written(as entries: [String]) -> Self {
        Self(spellings: spellings.map(\.text) + entries)
    }

    /// Whether one of them has a search key.
    ///
    /// - Parameter key: The search key.
    /// - Returns: True when one has.
    internal func contains(key: String) -> Bool { keys.contains(key) }

    /// Whether a record is the answer for one of them.
    ///
    /// - Parameters:
    ///   - record: The record.
    ///   - source: Its source.
    /// - Returns: True when it is.
    internal func contains(_ record: Record, source: SourceCode) -> Bool {
        source == PipelineConstants.generated && record.kind == .name
            && spellings.contains(ExactText(record.spelling.lowercased()))
    }

    /// Whether an entry is one of them, and only that: no source says it in American English.
    ///
    /// - Parameter entry: The entry.
    /// - Returns: True when it is.
    internal func contains(_ entry: Entry) -> Bool {
        entry.kind == .name && spellings.contains(ExactText(entry.spelling.lowercased()))
            && entry.pronunciations.filter(\.language.isAmericanEnglish)
                .allSatisfy { $0.sources == [PipelineConstants.generated] }
    }
}
