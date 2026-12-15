import Foundation

/// Tells a General IPA transcription that is likely British, not American, by D-141's evidence.
///
/// The pipeline refuses, logs, and counts such a Wiktionary pronunciation (D-141). The check
/// reads the source's string as given, before the General IPA reader (`03` §3.1).
public enum BritishTranscription {
    /// The vowel that marks a British transcription: əʊ, the British vowel of *go* (D-141).
    private static let britishVowel: [Unicode.Scalar] = ["ə", "ʊ"]

    /// The symbols that write an r sound: ɹ, r, ɻ, ɚ, ɝ, ɜ, and the rhotic hook (D-141, D-143).
    private static let rhoticSymbols: Set<Unicode.Scalar> = [
        "ɹ", "r", "ɻ", "ɚ", "ɝ", "ɜ", "\u{02DE}",
    ]

    /// The marks that may stand inside əʊ without changing it: the tie bars, the non-syllabic
    /// mark, and the length mark.
    private static let ignoredMarks: Set<Unicode.Scalar> = [
        "\u{0361}", "\u{035C}", "\u{032F}", "\u{02D0}",
    ]

    /// The vowel letters of a spelling that an r after them makes an r sound in American
    /// English (D-141).
    private static let vowelLetters: Set<Unicode.Scalar> = ["a", "e", "i", "o", "u", "y"]

    /// The letter r of a spelling.
    private static let letterR: Unicode.Scalar = "r"

    /// Whether a transcription is likely British (D-141).
    ///
    /// It is when it has the vowel əʊ (*gnosis* /ˈnəʊ.sɪs/), or when its spelling has an r right
    /// after a vowel letter while the transcription writes no r sound (*accordantly*
    /// /əˈkɔːdəntli/). An optional (ɹ) after a vowel is an r sound (*livre* /ˈliːvə(ɹ)/).
    ///
    /// - Parameters:
    ///   - ipa: The source's string, as given.
    ///   - spelling: The spelling the source gives it for.
    /// - Returns: True when the transcription is likely British.
    public static func isLikely(_ ipa: String, spelling: String) -> Bool {
        let symbols = ipa.decomposedStringWithCanonicalMapping.unicodeScalars.filter { scalar in
            !ignoredMarks.contains(scalar)
        }
        let pairs = zip(symbols, symbols.dropFirst())
        if pairs.contains(where: { [$0, $1] == britishVowel }) {
            return true
        }
        return hasRAfterVowel(spelling) && !symbols.contains(where: rhoticSymbols.contains)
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
