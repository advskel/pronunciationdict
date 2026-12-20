import Testing

/// One row of the speech form's tables in `03` §8: a word, its IPA, and what the voice is given.
internal struct SpeechVector: Sendable, CustomTestStringConvertible {
    /// The word, as spelled.
    internal let word: String

    /// Its pronunciation, in the stored form.
    internal let ipa: String

    /// Its speech forms, or for table 8.2 each part of the spelling with its speech form.
    internal let speech: String

    /// The row as the suite prints it: "Peabody ˈpibədi → ˈpi.bə.di".
    internal var testDescription: String { "\(word) \(ipa) → \(speech)" }
}
