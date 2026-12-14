/// What two American pronunciations must share to count as the same in the merge and when the
/// models' answers are combined (REQ-MRG-2, REQ-FB-6, D-27, D-112).
///
/// It is the pronunciation's phonemes in order, word by word, with secondary stress removed
/// first and every ɪ in a syllable without a stress mark read as ə. The only syllable of a
/// one-word, one-syllable pronunciation counts as unstressed. It is built from phonemes, not
/// from text, so a dot or a removed mark never joins two phonemes into one.
public struct SameSoundKey: Sendable, Hashable {
    /// The phonemes of each word, a vowel with primary stress written after the mark.
    private let words: [[String]]

    /// Makes the key of a pronunciation.
    ///
    /// - Parameter ipa: The pronunciation.
    public init(_ ipa: AmericanIPA) {
        // D-112: the lone syllable of a one-word, one-syllable pronunciation is unstressed.
        let isLone = ipa.words.count == 1 && ipa.words[0].count == 1
        words = ipa.words.map { syllables in
            syllables.flatMap { syllable in
                // D-27, D-112: secondary stress is removed first, so only primary counts.
                let isStressed = syllable.stress == .primary && !isLone
                return syllable.phonemes.map { phoneme in
                    guard IPASymbols.isVowel(phoneme) else {
                        return phoneme
                    }
                    if isStressed {
                        return String(IPASymbols.primaryMark) + phoneme
                    }
                    return phoneme == IPASymbols.reducibleVowel ? IPASymbols.schwa : phoneme
                }
            }
        }
    }
}
