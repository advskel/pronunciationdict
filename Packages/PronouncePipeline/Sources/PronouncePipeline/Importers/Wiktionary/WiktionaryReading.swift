import PronounceKit

/// One English Wiktionary entry as the importer keeps it: its spelling, kind, part of speech,
/// etymology, the American pronunciations it gives, and its borrowing link (`05` §3).
internal struct WiktionaryReading: Sendable {
    /// The spelling.
    internal let spelling: String

    /// The kind: `name` for a proper noun, else `word` (D-144).
    internal let kind: EntryKind

    /// Wiktionary's part of speech.
    internal let partOfSpeech: String

    /// The number of the entry's etymology among the word's, 1 for its first or only one.
    internal let etymology: Int

    /// Whether the entry belongs to the word's first or only etymology (D-148).
    internal var isFirstEtymology: Bool { etymology == WiktionaryTags.firstEtymology }

    /// The American pronunciations read, each with the verb-form tags its sound gives (D-142)
    /// and the usage its note gives (D-218).
    internal let pronunciations: [(ipa: AmericanIPA, tags: [PronunciationTag])]

    /// The entry's first borrowing link, if any (D-148).
    internal let link: WiktionaryLink?
}
