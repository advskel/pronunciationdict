/// The runs of consonants that may open a syllable between two vowels (REQ-SYL-3, A-5).
internal enum LegalOnsets {
    /// The clusters of two or three consonants that may open any syllable.
    private static let clusters: Set<[String]> = [
        ["p", "l"], ["p", "ɹ"], ["b", "l"], ["b", "ɹ"], ["t", "ɹ"], ["d", "ɹ"], ["k", "l"],
        ["k", "ɹ"], ["ɡ", "l"], ["ɡ", "ɹ"], ["f", "l"], ["f", "ɹ"], ["θ", "ɹ"], ["ʃ", "ɹ"],
        ["s", "l"], ["t", "w"], ["d", "w"], ["k", "w"], ["ɡ", "w"], ["s", "w"], ["θ", "w"],
        ["s", "p"], ["s", "t"], ["s", "k"], ["s", "m"], ["s", "n"], ["s", "f"], ["s", "p", "l"],
        ["s", "p", "ɹ"], ["s", "t", "ɹ"], ["s", "k", "ɹ"], ["s", "k", "w"],
    ]

    /// The clusters with j that may open a syllable only before u or ʊ.
    private static let clustersBeforeU: Set<[String]> = [
        ["p", "j"], ["b", "j"], ["f", "j"], ["v", "j"], ["k", "j"], ["ɡ", "j"], ["m", "j"],
        ["h", "j"], ["s", "p", "j"], ["s", "k", "j"],
    ]

    /// The vowels before which the clusters with j are legal.
    private static let vowelsAfterJ: Set<String> = ["u", "ʊ"]

    /// The pairs without a glide that open a syllable where a stress mark stands right before them
    /// (D-492).
    private static let affricatesAtMark: Set<[String]> = [["t", "s"], ["d", "z"]]

    /// The glides, which open a syllable with the consonant before them where a stress mark stands
    /// right before the two (D-492).
    private static let glides: Set<String> = ["w", "j"]

    /// The one consonant that never opens a syllable on its own.
    private static let neverAlone = "ŋ"

    /// Whether a run of consonants is a legal onset before a vowel.
    ///
    /// - Parameters:
    ///   - consonants: The run, in order; not empty.
    ///   - vowel: The phoneme right after the run.
    /// - Returns: True when the run may open the syllable of that vowel.
    internal static func isLegal(_ consonants: [String], before vowel: String) -> Bool {
        if consonants.count == 1 {
            return consonants[0] != neverAlone
        }
        return clusters.contains(consonants)
            || (clustersBeforeU.contains(consonants) && vowelsAfterJ.contains(vowel))
    }

    /// Whether a run of consonants opens a syllable where its source puts a stress mark right
    /// before it, though it is no legal onset elsewhere (REQ-SYL-3, D-492): ts or dz, or either of
    /// them or one other consonant with a w or a j after it.
    ///
    /// - Parameter consonants: The run, in order, from the mark to the vowel.
    /// - Returns: True when the run may stay whole.
    internal static func isLegalAtMark(_ consonants: [String]) -> Bool {
        guard let last = consonants.last, glides.contains(last) else {
            return affricatesAtMark.contains(consonants)
        }
        let opening = Array(consonants.dropLast())
        return affricatesAtMark.contains(opening)
            || (opening.count == 1 && opening[0] != neverAlone && !glides.contains(opening[0]))
    }

    /// Whether an ɹ stands where a stress mark makes it open the next syllable with a w or a j,
    /// as in *Borui* boʊˈɹweɪ, so that it is no part of the vowel before it (REQ-IPA-7,
    /// REQ-SYL-2, D-492).
    ///
    /// - Parameters:
    ///   - word: The word's phonemes.
    ///   - index: Where the ɹ stands.
    /// - Returns: True when it opens the next syllable so.
    internal static func opensAtMark(_ word: [IPASegment], rhoticAt index: Int) -> Bool {
        guard word[index].isMarked, index + IPASymbols.vowelAndRhotic < word.count else {
            return false
        }
        return glides.contains(word[index + 1].symbol)
            && word[index + IPASymbols.vowelAndRhotic].isStressedVowel
    }
}
