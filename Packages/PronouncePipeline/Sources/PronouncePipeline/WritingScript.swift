import Foundation
import PronounceKit

/// The scripts that languages are written in, by their ISO 15924 codes, from the system's locale
/// data and Unicode's character properties (REQ-ANS-3, D-472).
internal enum WritingScript {
    /// The script of the Latin letters.
    internal static let latin = "Latn"

    /// The scripts that stand for several, with the scripts of their characters.
    private static let parts: [String: Set<String>] = [
        "Aran": ["Arab"], "Hans": ["Hani"], "Hant": ["Hani"], "Hrkt": ["Hira", "Kana"],
        "Jpan": ["Hani", "Hira", "Kana"], "Kore": ["Hang", "Hani"],
    ]

    /// Further scripts that a language is written in besides its main one.
    private static let further: [String: Set<String>] = [
        "az": ["Arab", "Cyrl"], "cr": ["Latn"], "crh": ["Cyrl"], "dv": ["Arab"], "ha": ["Arab"],
        "iu": ["Latn"], "jv": ["Java"], "kk": ["Arab", "Latn"], "ks": ["Deva"], "ku": ["Arab"],
        "ky": ["Arab"], "lad": ["Latn"], "lzz": ["Geor"], "mn": ["Mong"], "mni": ["Mtei"],
        "ms": ["Arab"], "oj": ["Latn"], "pa": ["Arab"], "sat": ["Latn"], "sd": ["Deva"],
        "sh": ["Cyrl", "Latn"], "shi": ["Latn"], "tg": ["Arab"], "tk": ["Cyrl"], "tru": ["Syrc"],
        "tt": ["Latn"], "tzm": ["Tfng"], "ug": ["Cyrl"], "uz": ["Arab", "Cyrl"], "yi": ["Latn"],
        "za": ["Hani"],
    ]

    /// The language of Arabic.
    private static let arabic = "ar"

    /// The letters of the Arabic script that Persian or Urdu has and Arabic does not.
    private static let notArabic: Set<Unicode.Scalar> = ["ک", "ی", "گ", "چ", "پ", "ژ"]

    /// The scripts of a language's writing.
    ///
    /// - Parameter language: The language.
    /// - Returns: The scripts; none when the system does not know how it is written.
    internal static func scripts(of language: LanguageTag) -> Set<String> {
        let main = language.languageSubtag
        let likely = Locale.Language(
            identifier: Locale.Language(identifier: main).maximalIdentifier
        )
        .script?.identifier
        let own = likely.map { parts[$0] ?? [$0] } ?? []
        return own.union(further[main] ?? [])
    }

    /// Whether every letter of a text is of some of these scripts, and there is one.
    ///
    /// - Parameters:
    ///   - text: The text.
    ///   - scripts: The scripts.
    /// - Returns: True for 高橋 in Japanese's scripts, false in Korea's Hangul alone.
    internal static func isWritten(_ text: String, in scripts: Set<String>) -> Bool {
        guard !scripts.isEmpty else {
            return false
        }
        let own = scripts.sorted().map { "\\p{sc=\($0)}" }.joined()
        // A mark or a letter of no script, such as Japanese's ー, goes with any.
        let other = "[\\p{L}--[\(own)\\p{sc=Zyyy}\\p{sc=Zinh}]]"
        return text.range(of: "[\(own)]", options: .regularExpression) != nil
            && text.range(of: other, options: .regularExpression) == nil
    }

    /// Whether a text is written as a language writes: in its scripts, and Arabic without the
    /// letters that only Persian or Urdu has (REQ-ENT-10).
    ///
    /// - Parameters:
    ///   - text: The text.
    ///   - language: The language.
    /// - Returns: True for اكبر in Arabic, false for اکبر, which is Persian; false too for a
    ///   language whose scripts the system does not know.
    internal static func isWritten(_ text: String, in language: LanguageTag) -> Bool {
        isWritten(text, in: scripts(of: language))
            && !(language.languageSubtag == arabic
                && text.unicodeScalars.contains(where: notArabic.contains))
    }

    /// Whether a text has a Latin letter.
    ///
    /// - Parameter text: The text.
    /// - Returns: True for *Strapáč*.
    internal static func hasLatin(_ text: String) -> Bool {
        text.range(of: "\\p{sc=Latn}", options: .regularExpression) != nil
    }
}
