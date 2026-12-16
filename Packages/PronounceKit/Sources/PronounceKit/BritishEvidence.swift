/// Why a General IPA transcription is taken for another accent's (D-141, D-198).
public enum BritishEvidence: Sendable, Hashable, CustomStringConvertible {
    /// A word of the spelling has an r after a vowel letter, and the transcription's word has
    /// no r sound (D-141): the spelling's word.
    case missingR(String)

    /// A vowel pair American English lacks, as written without its marks, such as əʊ or ɛə
    /// (P-CONV-2).
    case vowelPair(String)

    /// The evidence in words, for the pipeline's log of refusals.
    public var description: String {
        switch self {
        case .missingR(let word):
            "no r sound for \(word)"

        case .vowelPair(let pair):
            "vowel pair \(pair)"
        }
    }
}
