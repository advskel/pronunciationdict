/// A phoneme of one word, with the stress of its syllable when it is a vowel.
internal struct IPASegment: Sendable, Hashable {
    /// The phoneme.
    internal var symbol: String

    /// The stress a mark gave this vowel; always unstressed for a consonant.
    internal var stress: Stress = .unstressed

    /// Whether a stress mark stands right before the phoneme, where a syllable may then begin
    /// (REQ-SYL-3, D-492).
    internal var isMarked = false

    /// Whether the phoneme is a vowel.
    internal var isVowel: Bool { IPASymbols.isVowel(symbol) }

    /// Whether the phoneme is a vowel with a stress mark.
    internal var isStressedVowel: Bool { isVowel && stress != .unstressed }
}
