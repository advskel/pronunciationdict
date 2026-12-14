import Foundation
import PronounceKit

/// The English name of a pronunciation's language, for the label `original` (P-ENT-2, D-129).
internal enum LanguageNames {
    /// The locale whose names are used: English, whatever the phone's language (REQ-UI-4).
    private static let english = Locale(identifier: "en")

    /// The English name of a language, without region or script.
    ///
    /// - Parameter language: The language.
    /// - Returns: Its name from the system's locale data, such as "Italian", or the code itself
    ///   when the system has no name for it.
    internal static func englishName(of language: LanguageTag) -> String {
        english.localizedString(forLanguageCode: language.languageSubtag) ?? language.code
    }
}
