/// Reads Misaki notation, as its dictionaries and the small model write it, into American English
/// IPA (REQ-CONV-2).
///
/// Most symbols are one phoneme each: Misaki writes the affricate as ʧ, so t followed by ʃ is two
/// phonemes. Only the pairs of the table (ʔn, ɜɹ, əɹ) and hw (D-133) are read together.
public enum MisakiReader {
    /// Misaki's flap symbols, which are always read as t.
    ///
    /// In the dictionary files a flap never stands for d (A-6). The importer's check of A-6
    /// lists the entries that use one (R1-3).
    public static let flapSymbols: Set<Character> = Set(flaps.map(Character.init))

    /// The flaps of the table of `03` §3.2: ɾ and T.
    private static let flaps: [Unicode.Scalar] = ["ɾ", "T"]

    /// The t that every flap is read as (A-6).
    private static let flapReading = "t"

    /// Misaki's own symbols other than the flaps, from the table of `03` §3.2.
    private static let symbols: [Unicode.Scalar: String] = [
        "A": "eɪ", "I": "aɪ", "O": "oʊ", "W": "aʊ", "Y": "ɔɪ", "ʤ": "dʒ", "ʧ": "tʃ", "ᵊ": "ə",
        "ᵻ": "ɪ", "ɐ": "ə", "ʔ": "t",
    ]

    /// How many symbols a pair uses.
    private static let pairLength = 2

    /// The pairs read as one, before their first symbol alone: the table's, and hw as w (D-133).
    private static let pairs: [String: [String]] = [
        "ʔn": ["t", "ə", "n"], "ɜɹ": ["ɝ"], "əɹ": ["ɚ"], "hw": ["w"],
    ]

    /// The symbols Misaki shares with American English IPA, read as themselves.
    private static let shared: Set<Unicode.Scalar> = [
        "b", "d", "f", "h", "j", "k", "l", "m", "n", "p", "s", "t", "v", "w", "z", "ɡ", "ŋ", "ɹ",
        "ʃ", "ʒ", "ð", "θ", "ə", "i", "u", "ɑ", "ɔ", "ɛ", "ɜ", "ɪ", "ʊ", "ʌ", "æ",
    ]

    /// The symbols used only for British English, which reject the string.
    private static let britishOnly: Set<Unicode.Scalar> = ["a", "Q", "ɒ", "ː"]

    /// The stress marks; each applies to the next vowel, wherever it stands, and several before one
    /// vowel count as one, the primary if any is (D-261).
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

    /// Reads the small model's answer for a query of several words, one Misaki string for each
    /// word, as one pronunciation (REQ-FB-2).
    ///
    /// When there are several words, a word of one syllable without a primary stress takes it,
    /// in place of any secondary stress it had (D-261): *Dad Gruhn*, `dˌæd` and `ɡɹˌʌn`, is
    /// ˈdæd ˈɡɹʌn. An answer of one word that has a secondary stress and no primary takes the
    /// primary where its first secondary stands (D-299): *daggy* `dˌæɡi` is ˈdæɡi.
    ///
    /// - Parameter words: Each word's answer, in order.
    /// - Returns: The pronunciation, normalized (REQ-IPA-8).
    /// - Throws: `NotationError` as `read(_:form:)` throws it.
    public static func read(words: [String]) throws(NotationError) -> AmericanIPA {
        var tokenWords: [[IPAToken]] = []
        for word in words {
            for part in word.decomposedStringWithCanonicalMapping.split(separator: " ") {
                tokenWords.append(try tokens(of: Array(part.unicodeScalars)))
            }
        }
        if tokenWords.count > 1 {
            tokenWords = tokenWords.map(stressingOneSyllable)
        } else {
            tokenWords = tokenWords.map(promotingFirstSecondary)
        }
        do {
            return try AmericanIPA(tokens: tokenWords)
        } catch {
            throw .invalid(error)
        }
    }

    /// A word with a secondary stress and no primary, with the primary where its first secondary
    /// stands (D-299).
    ///
    /// *daggy* `dˌæɡi` is ˈdæɡi. Any other word is unchanged.
    ///
    /// - Parameter word: The word's tokens.
    /// - Returns: The tokens.
    private static func promotingFirstSecondary(_ word: [IPAToken]) -> [IPAToken] {
        guard !word.contains(.stress(.primary)),
            let first = word.firstIndex(of: .stress(.secondary))
        else {
            return word
        }
        var promoted = word
        promoted[first] = .stress(.primary)
        return promoted
    }

    /// A word of one syllable with the primary stress in place of any other mark (D-261); any
    /// other word unchanged.
    ///
    /// - Parameter word: The word's tokens.
    /// - Returns: The tokens.
    private static func stressingOneSyllable(_ word: [IPAToken]) -> [IPAToken] {
        let vowels = word.filter { token in
            if case .phoneme(let phoneme) = token {
                return IPASymbols.isVowel(phoneme)
            }
            return false
        }
        guard vowels.count == 1, !word.contains(.stress(.primary)) else {
            return word
        }
        return [.stress(.primary)] + word.filter { $0 != .stress(.secondary) }
    }

    /// Reads one word into its tokens, before normalizing.
    ///
    /// - Parameter scalars: The word's symbols, split into letters and marks.
    /// - Returns: Its tokens.
    /// - Throws: `NotationError` for a symbol the table does not hold.
    internal static func tokens(of scalars: [Unicode.Scalar]) throws(NotationError) -> [IPAToken] {
        var tokens: [IPAToken] = []
        // Where the mark waiting for its vowel stands, if one does (D-261).
        var waitingMark: Int?
        var index = 0
        while index < scalars.count {
            let scalar = scalars[index]
            if index + 1 < scalars.count,
                let phonemes = pairs[String(scalar) + String(scalars[index + 1])]
            {
                for phoneme in phonemes {
                    tokens.append(.phoneme(phoneme))
                    if IPASymbols.isVowel(phoneme) {
                        waitingMark = nil
                    }
                }
                index += Self.pairLength
                continue
            }
            guard let token = try Self.token(for: scalar) else {
                throw .unreadableLetter(in: scalars, at: index)
            }
            index += 1
            switch token {
            case .stress(let stress):
                // D-261: several marks before one vowel count as one, the primary if any is.
                if let waiting = waitingMark {
                    if stress == .primary {
                        tokens[waiting] = .stress(.primary)
                    }
                } else {
                    waitingMark = tokens.count
                    tokens.append(token)
                }

            case .phoneme(let phoneme):
                tokens.append(token)
                if IPASymbols.isVowel(phoneme) {
                    waitingMark = nil
                }
            }
        }
        return tokens
    }

    /// Reads one symbol.
    ///
    /// - Parameter scalar: The symbol.
    /// - Returns: Its token, or nil for a symbol the table does not hold.
    /// - Throws: `NotationError.britishOnlySymbol` for a British-only symbol.
    private static func token(for scalar: Unicode.Scalar) throws(NotationError) -> IPAToken? {
        if let stress = stressMarks[scalar] {
            return .stress(stress)
        }
        if flaps.contains(scalar) {
            return .phoneme(flapReading)
        }
        if let phoneme = symbols[scalar] {
            return .phoneme(phoneme)
        }
        if shared.contains(scalar) {
            return .phoneme(String(scalar))
        }
        if britishOnly.contains(scalar) {
            throw .britishOnlySymbol(String(scalar))
        }
        return nil
    }
}
