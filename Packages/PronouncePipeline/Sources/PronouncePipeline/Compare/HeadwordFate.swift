/// What becomes of a headword of Wiktionary that has no entry (REQ-GEN-1, D-446).
internal enum HeadwordFate: Sendable {
    /// It is listed, also when the lookup corrects it to another word (step 4), which would take a
    /// rare word for a common one.
    case asked

    /// The lookup builds it from an entry, as a plural (step 3).
    case builtForm

    /// It is a phrase whose every word the dictionary has.
    case knownWords

    /// It is a sound without a vowel letter, such as *shh*, and no word to read (D-345, D-461).
    case notRead
}
