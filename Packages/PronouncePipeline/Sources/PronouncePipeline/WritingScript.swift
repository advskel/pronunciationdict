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
        "az": ["Arab", "Cyrl"], "crh": ["Cyrl"], "ha": ["Arab"], "kk": ["Arab", "Latn"],
        "ks": ["Deva"], "ku": ["Arab"], "ky": ["Arab"], "lad": ["Latn"], "mn": ["Mong"],
        "ms": ["Arab"], "pa": ["Arab"], "sat": ["Latn"], "sd": ["Deva"], "sh": ["Cyrl", "Latn"],
        "tg": ["Arab"], "tk": ["Cyrl"], "tt": ["Latn"], "ug": ["Cyrl"], "uz": ["Arab", "Cyrl"],
        "yi": ["Latn"], "za": ["Hani"],
    ]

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

    /// Whether a text has a Latin letter.
    ///
    /// - Parameter text: The text.
    /// - Returns: True for *Strapáč*.
    internal static func hasLatin(_ text: String) -> Bool {
        text.range(of: "\\p{sc=Latn}", options: .regularExpression) != nil
    }
}
