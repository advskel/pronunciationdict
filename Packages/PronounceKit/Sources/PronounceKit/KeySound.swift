/// What one spelling of a respelling key reads as (`03` §3.6).
internal enum KeySound: Sendable, Hashable {
    /// One vowel that depends on the syllable's stress, as "uh" is ʌ or ə and "er" is ɝ or ɚ.
    case byStress(stressed: String, unstressed: String)

    /// The same phonemes in any syllable.
    case fixed([String])

    /// The phonemes in a syllable with or without stress.
    ///
    /// - Parameter isStressed: Whether the syllable is stressed.
    /// - Returns: The phonemes.
    internal func phonemes(isStressed: Bool) -> [String] {
        switch self {
        case .fixed(let phonemes):
            phonemes

        case .byStress(let stressed, let unstressed):
            [isStressed ? stressed : unstressed]
        }
    }
}
