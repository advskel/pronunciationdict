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
}
