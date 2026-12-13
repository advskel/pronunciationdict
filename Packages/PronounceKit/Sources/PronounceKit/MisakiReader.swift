/// Reads Misaki notation, as its dictionaries and the small model write it, into American English
/// IPA (REQ-CONV-2).
///
/// Each symbol is one phoneme and is never joined to the next: Misaki writes the affricate as ʧ,
/// so t followed by ʃ is two phonemes.
public enum MisakiReader {
    /// Misaki's own symbols, from the table of `03` §3.2; the flap is always t (A-6).
    private static let symbols: [Unicode.Scalar: [String]] = [
        "A": ["eɪ"], "I": ["aɪ"], "O": ["oʊ"], "W": ["aʊ"], "Y": ["ɔɪ"], "ʤ": ["dʒ"], "ʧ": ["tʃ"],
        "ᵊ": ["ə"], "ᵻ": ["ɪ"], "ɐ": ["ə"], "ɾ": ["t"], "T": ["t"], "ʔ": ["t"],
    ]

    /// How many symbols a pair uses.
    private static let pairLength = 2

    /// The pairs read as one, before their first symbol alone.
    private static let pairs: [String: [String]] = [
        "ʔn": ["t", "ə", "n"], "ɜɹ": ["ɝ"], "əɹ": ["ɚ"],
    ]

    /// The symbols Misaki shares with American English IPA, read as themselves.
    private static let shared: Set<Unicode.Scalar> = [
        "b", "d", "f", "h", "j", "k", "l", "m", "n", "p", "s", "t", "v", "w", "z", "ɡ", "ŋ", "ɹ",
        "ʃ", "ʒ", "ð", "θ", "ə", "i", "u", "ɑ", "ɔ", "ɛ", "ɜ", "ɪ", "ʊ", "ʌ", "æ",
    ]

    /// The symbols used only for British English, which reject the string.
    private static let britishOnly: Set<Unicode.Scalar> = ["a", "Q", "ɒ", "ː"]

    /// The stress marks; each applies to the next vowel, wherever it stands.
    private static let stressMarks: [Unicode.Scalar: Stress] = ["ˈ": .primary, "ˌ": .secondary]

    /// Reads a string, such as `pˈibˌɑdi`.
    ///
    /// - Parameters:
    ///   - text: The string, with words separated by spaces.
    ///   - form: Whether the rows of table 2.1 that merge sounds apply (REQ-IPA-10).
    /// - Returns: The pronunciation, normalized (REQ-IPA-8).
    /// - Throws: `NotationError.britishOnlySymbol` or `.unreadableSymbol` with the symbol, and
    ///   `NotationError.invalid` when the phonemes cannot be normalized.
    public static func read(_ text: String, form: IPAForm = .generalAmerican)
        throws(NotationError) -> AmericanIPA
    {
        var words: [[IPAToken]] = []
        for word in text.decomposedStringWithCanonicalMapping.split(separator: " ") {
            words.append(try tokens(of: Array(word.unicodeScalars)))
        }
        do {
            return try AmericanIPA(tokens: words, form: form)
        } catch {
            throw .invalid(error)
        }
    }

    /// Reads one word.
    ///
    /// - Parameter scalars: The word's symbols.
    /// - Returns: Its tokens.
    /// - Throws: `NotationError` for a symbol the table does not hold.
    private static func tokens(of scalars: [Unicode.Scalar]) throws(NotationError) -> [IPAToken] {
        var tokens: [IPAToken] = []
        var index = 0
        while index < scalars.count {
            let scalar = scalars[index]
            if index + 1 < scalars.count,
                let phonemes = pairs[String(scalar) + String(scalars[index + 1])]
            {
                tokens += phonemes.map(IPAToken.phoneme)
                index += Self.pairLength
                continue
            }
            tokens += try Self.tokens(for: scalar)
            index += 1
        }
        return tokens
    }

    /// Reads one symbol.
    ///
    /// - Parameter scalar: The symbol.
    /// - Returns: Its tokens.
    /// - Throws: `NotationError` for a British-only or unknown symbol.
    private static func tokens(for scalar: Unicode.Scalar) throws(NotationError) -> [IPAToken] {
        if let stress = stressMarks[scalar] {
            return [.stress(stress)]
        }
        if let phonemes = symbols[scalar] {
            return phonemes.map(IPAToken.phoneme)
        }
        if shared.contains(scalar) {
            return [.phoneme(String(scalar))]
        }
        if britishOnly.contains(scalar) {
            throw .britishOnlySymbol(String(scalar))
        }
        throw .unreadableSymbol(String(scalar))
    }
}
