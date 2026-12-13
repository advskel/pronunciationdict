/// One piece of a pronunciation as a reader hands it over: a phoneme or a stress mark.
///
/// A reader that knows where its phonemes begin and end passes tokens, so that two phonemes that
/// would read as one (t and ʃ) are never joined by accident (REQ-IPA-3, REQ-IPA-4).
public enum IPAToken: Sendable, Hashable {
    /// A phoneme of REQ-IPA-1, or the ɜ of table 2.1.
    case phoneme(String)

    /// A stress mark, which applies to the next vowel of its word.
    case stress(Stress)
}
