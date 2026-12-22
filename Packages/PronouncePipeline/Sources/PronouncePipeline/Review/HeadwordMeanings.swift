/// What Wiktionary's pages say of its small words' meanings, by headword (REQ-REV-1, REQ-REV-2):
/// whether a word has one part of speech and one etymology, so that its sounds can only be
/// variants, or several.
internal struct HeadwordMeanings: Sendable, Hashable {
    /// The words with one part of speech and one etymology.
    internal private(set) var single: Set<String> = []

    /// The words with two parts of speech or etymologies.
    internal private(set) var several: Set<String> = []

    /// The words with two etymologies that each have a pronunciation.
    internal private(set) var saidByOrigin: Set<String> = []

    /// Knows nothing.
    internal init() {
        // Every set starts empty.
    }

    /// Takes in what the importer read.
    ///
    /// - Parameter readings: The English entries read.
    internal init(readings: [WiktionaryReading]) {
        for (word, group) in Dictionary(grouping: readings, by: \.spelling) {
            let etymologies = Set(group.map(\.etymology))
            if etymologies.count == 1, Set(group.map(\.partOfSpeech)).count == 1 {
                single.insert(word)
            } else {
                several.insert(word)
            }
            if Set(group.filter { !$0.pronunciations.isEmpty }.map(\.etymology)).count > 1 {
                saidByOrigin.insert(word)
            }
        }
    }
}
