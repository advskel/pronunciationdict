import Foundation
import PronounceKit

/// The English name of a pronunciation's language, for the label `original` (P-ENT-2, D-129).
public enum LanguageNames {
    /// The locale whose names are used: English, whatever the phone's language (REQ-UI-4).
    private static let english = Locale(identifier: "en")

    /// The length of an extended language subtag (RFC 5646 §2.2.2).
    private static let extlangLength = 3

    /// The first subtags that an extended language subtag can follow, as the registry of RFC 5646
    /// lists them; after any other, such as `gem` in Wiktionary's `gem-pro` (Proto-Germanic), three
    /// small letters are no language.
    private static let extlangPrefixes: Set<Substring> = [
        "ar", "kok", "lv", "ms", "sgn", "sw", "uz", "zh",
    ]

    /// The English name of a language, without region or script.
    ///
    /// - Parameter language: The language.
    /// - Returns: Its name from the system's locale data, such as "Italian", or the code itself
    ///   when the system has no name for it.
    internal static func englishName(of language: LanguageTag) -> String {
        knownName(of: language) ?? language.code
    }

    /// The English name of a language, without region or script, if the system has one (D-129).
    ///
    /// - Parameter language: The language.
    /// - Returns: Its name, or nil when only its code could be shown.
    public static func knownName(of language: LanguageTag) -> String? {
        let code = languageCode(of: language)
        return english.localizedString(forLanguageCode: code).flatMap { $0 == code ? nil : $0 }
    }

    /// The code that names a tag's language.
    ///
    /// It is the extended language subtag when there is one, which RFC 5646 makes a language of
    /// its own (`zh-yue` is `yue`, Cantonese), and otherwise the first subtag. Only region,
    /// script, and what follows them are left out (D-129, R1-30).
    ///
    /// - Parameter language: The tag, well-formed and in canonical case (REQ-ENT-3).
    /// - Returns: The language's code.
    private static func languageCode(of language: LanguageTag) -> String {
        let subtags = language.code.split(separator: "-")
        guard let first = subtags.first, extlangPrefixes.contains(first) else {
            return String(subtags.first ?? "")
        }
        // In canonical case, only an extended language subtag is three small letters after the
        // first subtag: a script has four letters, and a region is capitals or digits.
        let extlangs = subtags.dropFirst().prefix { subtag in
            subtag.count == extlangLength && subtag.allSatisfy { $0.isASCII && $0.isLowercase }
        }
        return String(extlangs.last ?? first)
    }
}
