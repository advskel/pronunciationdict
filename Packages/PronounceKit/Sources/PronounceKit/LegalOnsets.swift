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
}
