/// The letters and sounds that agree, by which the importer tells which word of a name is
/// pronounced when several fit (`05` table 3.4, REQ-IMP-4, D-408).
extension PipelineConstants {
    /// `05` table 3.4: the consonants each letter may spell.
    internal static let consonantsOfLetters: [Character: Set<String>] = [
        "b": ["b"], "c": ["k", "s", "tʃ", "ʃ"], "d": ["d", "dʒ", "t", "ð"], "f": ["f", "v"],
        "g": ["ɡ", "dʒ", "ʒ", "k", "f", "ŋ"], "h": ["h"], "j": ["dʒ", "ʒ", "h"], "k": ["k"],
        "l": ["l"], "m": ["m"], "n": ["n", "ŋ"], "p": ["p", "f", "b"], "q": ["k"],
        "r": ["ɹ", "ɝ", "ɚ"], "s": ["s", "z", "ʃ", "ʒ"], "t": ["t", "θ", "ð", "ʃ", "tʃ", "d"],
        "v": ["v", "f"], "w": ["w", "v"], "x": ["k", "s", "z", "ɡ"], "z": ["z", "s", "t"],
    ]

    /// `05` table 3.4: the letters after which an h spells no sound of its own.
    internal static let lettersBeforeSilentH: Set<Character> = [
        "c", "s", "t", "p", "g", "w", "r", "k", "z",
    ]

    /// REQ-IMP-4, D-408: how much better another word of a name must agree with a pronunciation
    /// to be the one pronounced.
    internal static let clearlyBetterAgreement = 0.2

    /// REQ-IMP-4, D-416: how much better than another word an abbreviation right before a
    /// pronunciation must agree with it to be the word pronounced.
    internal static let abbreviationAgreement = 0.1

    /// REQ-IMP-4, D-416: the words that may stand between an abbreviation and its pronunciation.
    internal static let wordsBeforePronunciation: Set<String> = [
        "also", "as", "commonly", "is", "often", "officially", "pronounced", "sometimes",
        "usually",
    ]

    /// REQ-IMP-4, D-416: the endings of a plural whose title is the singular, the longer first.
    internal static let pluralEndings = ["es", "s"]

    /// REQ-IMP-4, D-416: the sounds a plural's pronunciation ends in.
    internal static let pluralSounds: Set<String> = ["s", "z"]

    /// `05` §3, D-417: the vowels a British transcription ends in where an American one has an r.
    internal static let vowelsBeforeSilentR: Set<String> = ["ə", "ɑ", "ɔ"]

    /// `05` §3, D-417: how a word whose last sound has an r ends, the longer ending first.
    internal static let rhoticEndings = ["re", "r"]

    /// `05` §3, D-417: the ɹ whose presence before a last vowel shows that the r is said.
    internal static let rhotic = "ɹ"
}
