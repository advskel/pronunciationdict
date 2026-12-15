/// Reads ARPAbet, as CMUdict and AmEPD write it, into American English IPA (REQ-CONV-3).
public enum ARPAbetReader {
    /// The vowels, with AX and AXR, read with any stress.
    private static let vowels: [String: String] = [
        "AA": "ɑ", "AE": "æ", "AH": "ʌ", "AO": "ɔ", "AW": "aʊ", "AX": "ə", "AXR": "ɚ", "AY": "aɪ",
        "EH": "ɛ", "ER": "ɝ", "EY": "eɪ", "IH": "ɪ", "IY": "i", "OW": "oʊ", "OY": "ɔɪ", "UH": "ʊ",
        "UW": "u",
    ]

    /// The vowels that are written otherwise when unstressed: AH0 is ə and ER0 is ɚ.
    private static let unstressedVowels: [String: String] = ["AH": "ə", "ER": "ɚ"]

    /// The consonants.
    private static let consonants: [String: String] = [
        "B": "b", "CH": "tʃ", "D": "d", "DH": "ð", "F": "f", "G": "ɡ", "HH": "h", "JH": "dʒ",
        "K": "k", "L": "l", "M": "m", "N": "n", "NG": "ŋ", "P": "p", "R": "ɹ", "S": "s", "SH": "ʃ",
        "T": "t", "TH": "θ", "V": "v", "W": "w", "Y": "j", "Z": "z", "ZH": "ʒ",
    ]

    /// The h that is left out before W (D-133).
    private static let breathyH = "HH"

    /// The W that HH is left out before (D-133).
    private static let labialW = "W"

    /// The stress each digit gives; 0 or no digit is unstressed.
    private static let stressDigits: [Character: Stress] = [
        "0": .unstressed, "1": .primary, "2": .secondary,
    ]

    /// Reads one word, such as `K AE1 R IY0`.
    ///
    /// - Parameters:
    ///   - text: The phonemes, separated by spaces.
    ///   - form: Whether the rows of table 2.1 that merge sounds apply (REQ-IPA-10).
    /// - Returns: The pronunciation, normalized (REQ-IPA-8).
    /// - Throws: `NotationError.unreadableSymbol` with the token for one the table does not hold,
    ///   and `NotationError.invalid` when the phonemes cannot be normalized.
    public static func read(_ text: String, form: IPAForm = .generalAmerican)
        throws(NotationError) -> AmericanIPA
    {
        let symbols = text.split(separator: " ").map(String.init)
        var tokens: [IPAToken] = []
        for (index, symbol) in symbols.enumerated() {
            // HH followed by W is w (D-133).
            if symbol == breathyH, index + 1 < symbols.count, symbols[index + 1] == labialW {
                continue
            }
            tokens += try Self.tokens(for: symbol)
        }
        do {
            return try AmericanIPA(tokens: tokens.isEmpty ? [] : [tokens], form: form)
        } catch {
            throw .invalid(error)
        }
    }

    /// Reads one ARPAbet token.
    ///
    /// - Parameter token: A phoneme, with a stress digit when it is a vowel.
    /// - Returns: The phoneme, after its stress mark when it has one.
    /// - Throws: `NotationError.unreadableSymbol` for an unknown phoneme or digit.
    private static func tokens(for token: String) throws(NotationError) -> [IPAToken] {
        if let consonant = consonants[token] {
            return [.phoneme(consonant)]
        }
        var base = token
        var stress = Stress.unstressed
        if let last = token.last, last.isNumber {
            guard let digitStress = stressDigits[last] else {
                throw .unreadableSymbol(token)
            }
            stress = digitStress
            base = String(token.dropLast())
        }
        guard let vowel = vowels[base] else {
            throw .unreadableSymbol(token)
        }
        // "0 or none is unstressed": AH and ER take their unstressed form (`03` §3.3).
        guard stress != .unstressed else {
            return [.phoneme(unstressedVowels[base] ?? vowel)]
        }
        return [.stress(stress), .phoneme(vowel)]
    }
}
