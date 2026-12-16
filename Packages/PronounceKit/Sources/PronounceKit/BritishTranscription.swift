import Foundation

/// Tells a General IPA transcription that is likely of another accent, not American, by the
/// evidence of D-141 and D-198.
///
/// The pipeline refuses, logs, and counts such a Wiktionary pronunciation (D-141). The check
/// reads the source's string as given, before the General IPA reader (`03` §3.1).
public enum BritishTranscription {
    /// The symbols that write an r sound: ɹ, r, ɻ, ɚ, ɝ, ɜ, and the rhotic hook (D-141, D-143).
    private static let rhoticSymbols: Set<Unicode.Scalar> = [
        "ɹ", "r", "ɻ", "ɚ", "ɝ", "ɜ", "\u{02DE}",
    ]

    /// The consonant r, which may follow a centering vowel pair (D-198, D-216).
    private static let consonantR: Set<Unicode.Scalar> = ["ɹ", "r", "ɻ"]

    /// The marks that may stand inside a vowel pair without changing it, and the parentheses,
    /// which do not hide a pair from the check (*leukocyte* `ˈluːkə(ʊ)saɪt`): the tie bars, the
    /// non-syllabic mark, the length mark, and the parentheses.
    private static let ignoredMarks: Set<Unicode.Scalar> = [
        "\u{0361}", "\u{035C}", "\u{032F}", "\u{02D0}", "(", ")",
    ]

    /// The marks that stand between a vowel pair and an r without parting them: the syllable
    /// dot and the stress marks.
    private static let transparentMarks: Set<Unicode.Scalar> = [".", "ˈ", "ˌ", "'", ","]

    /// The marks that separate the words of a transcription: a space, the linking mark, and the
    /// bar (D-143).
    private static let wordBreaks: Set<Unicode.Scalar> = [" ", "\u{203F}", "|"]

    /// The vowel letters of a transcription, for telling a linking r (D-198).
    private static let vowelSymbols: Set<Unicode.Scalar> = [
        "i", "ɪ", "e", "ɛ", "æ", "ɑ", "ɔ", "o", "ʊ", "u", "ʌ", "ə", "a", "ɝ", "ɚ", "ɜ", "ɒ", "ᵻ",
        "ɨ", "ᵿ", "ɐ",
    ]

    /// The vowel letters of a spelling that an r after them makes an r sound in American
    /// English (D-141).
    private static let vowelLetters: Set<Unicode.Scalar> = ["a", "e", "i", "o", "u", "y"]

    /// The letter r of a spelling.
    private static let letterR: Unicode.Scalar = "r"

    /// How many symbols a vowel pair has.
    private static let pairLength = 2

    /// The characters that separate the words of a spelling: spaces and the hyphens of P-KEY-5.
    private static let spellingBreaks = KitConstants.hyphens

    /// Whether a transcription is likely of another accent (D-141, D-198).
    ///
    /// - Parameters:
    ///   - ipa: The source's string, as given.
    ///   - spelling: The spelling the source gives it for.
    /// - Returns: True when `evidence(_:spelling:)` finds any.
    public static func isLikely(_ ipa: String, spelling: String) -> Bool {
        evidence(ipa, spelling: spelling) != nil
    }

    /// The evidence that a transcription is of another accent, if there is any (D-141, D-198).
    ///
    /// There is when it holds a vowel pair of P-CONV-2 (*gnosis* /ˈnəʊ.sɪs/, *hyphen*
    /// /ˈhʌɪfən/), or when a word of its spelling has an r right after a vowel letter while the
    /// transcription's word writes no r sound (*accordantly* /əˈkɔːdəntli/; *Northern Cyprus*
    /// /ˌnɔːðən ˈsaɪpɹəs/, judged word by word). An optional (ɹ) after a vowel is an r sound
    /// (*livre* /ˈliːvə(ɹ)/). The pair ɪə, ʊə, or ɛə before an r that no vowel follows is read by
    /// the reader as ɪɹ, ʊɹ, or ɛɹ (D-216, *Saoirse* /ˈsɪəɹʃə/), and is no evidence; before an r
    /// that a vowel follows it is the linking r of a non-rhotic accent (*precarious*
    /// /pɹɪˈkɛəɹiəs/).
    ///
    /// - Parameters:
    ///   - ipa: The source's string, as given.
    ///   - spelling: The spelling the source gives it for.
    /// - Returns: The first evidence found: a vowel pair, else the r test's.
    public static func evidence(_ ipa: String, spelling: String) -> BritishEvidence? {
        let symbols = Array(
            ipa.decomposedStringWithCanonicalMapping.unicodeScalars.filter { scalar in
                !ignoredMarks.contains(scalar)
            })
        if let pair = foreignPair(in: symbols) {
            return .vowelPair(pair)
        }
        return wordWithoutR(symbols, spelling: spelling).map(BritishEvidence.missingR)
    }

    /// The first vowel pair of P-CONV-2 in a transcription (D-141, D-198).
    ///
    /// A pair whose first vowel ends a phoneme of REQ-IPA-3, as ɪ ends aɪ in *fiery*
    /// /ˈfaɪəɹi/, is no pair.
    ///
    /// - Parameter symbols: The transcription, without the ignored marks.
    /// - Returns: The pair, or nil.
    private static func foreignPair(in symbols: [Unicode.Scalar]) -> String? {
        for index in symbols.indices.dropLast() {
            let pair = String(String.UnicodeScalarView(symbols[index...(index + 1)]))
            if index > 0 {
                let before = String(String.UnicodeScalarView(symbols[(index - 1)...index]))
                if IPASymbols.twoLetterPhonemes.contains(before) {
                    continue
                }
            }
            if KitConstants.centeringVowelPairs.contains(pair) {
                if let rIndex = indexOfR(in: symbols, from: index + pairLength) {
                    if isVowel(in: symbols, after: rIndex) {
                        // A linking r: a vowel follows the r (D-198).
                        return pair
                    }
                    // ɪər, ɛər, ʊər before no vowel read as ɪɹ, ɛɹ, ʊɹ (D-216).
                    continue
                }
            }
            if KitConstants.foreignVowelPairs.contains(pair) {
                return pair
            }
        }
        return nil
    }

    /// Where an r stands at a place, past any dots and stress marks.
    ///
    /// - Parameters:
    ///   - symbols: The transcription.
    ///   - start: Where to look.
    /// - Returns: The r's index, or nil when no r stands there.
    private static func indexOfR(in symbols: [Unicode.Scalar], from start: Int) -> Int? {
        var index = start
        while index < symbols.count, transparentMarks.contains(symbols[index]) {
            index += 1
        }
        guard index < symbols.count, consonantR.contains(symbols[index]) else {
            return nil
        }
        return index
    }

    /// Whether a vowel follows a place, past any dots and stress marks.
    ///
    /// - Parameters:
    ///   - symbols: The transcription.
    ///   - place: The place, such as an r's index.
    /// - Returns: True when a vowel comes next.
    private static func isVowel(in symbols: [Unicode.Scalar], after place: Int) -> Bool {
        var index = place + 1
        while index < symbols.count, transparentMarks.contains(symbols[index]) {
            index += 1
        }
        return index < symbols.count && vowelSymbols.contains(symbols[index])
    }

    /// The first word of a spelling with an r after a vowel letter whose transcription has no r
    /// sound (D-141), judged word by word (D-198).
    ///
    /// The words are matched in order when both have as many; otherwise the whole spelling is
    /// judged against the whole transcription.
    ///
    /// - Parameters:
    ///   - symbols: The transcription, without the ignored marks.
    ///   - spelling: The spelling.
    /// - Returns: The spelling's word, or nil.
    private static func wordWithoutR(_ symbols: [Unicode.Scalar], spelling: String) -> String? {
        let ipaWords = symbols.split(whereSeparator: wordBreaks.contains)
        let spellingWords = spelling.split { $0.isWhitespace || spellingBreaks.contains($0) }
        let pairs: [(spelling: String, ipa: [Unicode.Scalar])] =
            ipaWords.count == spellingWords.count && !ipaWords.isEmpty
            ? zip(spellingWords, ipaWords).map { (String($0), Array($1)) }
            : [(spelling, symbols)]
        return pairs.first { pair in
            hasRAfterVowel(pair.spelling) && !pair.ipa.contains(where: rhoticSymbols.contains)
        }?.spelling
    }

    /// Whether a spelling has the letter r right after a vowel letter, in either case and
    /// whatever marks the vowel carries.
    ///
    /// - Parameter spelling: The spelling.
    /// - Returns: True when a vowel letter is followed by r.
    private static func hasRAfterVowel(_ spelling: String) -> Bool {
        let letters = spelling.lowercased().decomposedStringWithCanonicalMapping.unicodeScalars
            .filter { !isMark($0) }
        return zip(letters, letters.dropFirst()).contains { vowel, next in
            vowelLetters.contains(vowel) && next == letterR
        }
    }

    /// Whether a scalar is a combining mark.
    ///
    /// - Parameter scalar: A scalar.
    /// - Returns: True for a nonspacing, spacing, or enclosing mark.
    private static func isMark(_ scalar: Unicode.Scalar) -> Bool {
        switch scalar.properties.generalCategory {
        case .nonspacingMark, .spacingMark, .enclosingMark:
            true

        default:
            false
        }
    }
}
