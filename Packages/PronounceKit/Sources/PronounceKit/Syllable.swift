/// One syllable of a word: its opening consonants, its nucleus, and its closing consonants
/// (`03` §4).
internal struct Syllable: Sendable, Hashable {
    /// The consonants that open the syllable.
    internal var onset: [String]

    /// The vowel, or a vowel and the ɹ it took (REQ-SYL-2).
    internal var nucleus: [String]

    /// The consonants that close the syllable.
    internal var coda: [String]

    /// The stress of the syllable's vowel.
    internal var stress: Stress

    /// Whether the opening consonants are a pair that opens a syllable only where its source puts
    /// the stress mark, so that none of them closes the syllable before (REQ-SYL-3, REQ-SYL-4,
    /// D-492).
    internal var opensAtMark = false

    /// The syllable's phonemes in order.
    internal var phonemes: [String] { onset + nucleus + coda }
}
