import Foundation
import PronounceKit

// swift-format's NoAccessLevelOnExtensionDeclaration keeps the access on each member.
/// The line of a name's native form (REQ-UI-11, REQ-A11Y-1, D-472 to D-474).
extension DisplayTexts {
    /// What sets a run of the native line apart, for the screen to style.
    public enum NativePart: Sendable, Hashable {
        /// A spelling in the native language.
        case spelling

        /// A sound in IPA.
        case sound
    }

    /// The isolates of Unicode's bidirectional algorithm, which keep a spelling written from right
    /// to left in its place in the line.
    private static let isolates = (open: "\u{2068}", close: "\u{2069}")

    /// The language whose forms the characters of a simplified Chinese spelling take.
    private static let simplified = "zh-Hans"

    /// The language whose forms the characters of a traditional Chinese spelling take.
    private static let traditional = "zh-Hant"

    /// The code of Chinese, whose two scripts share characters.
    private static let chinese = "zh"

    /// The label of a native line: "Japanese (original)", or "Slovak name" when neither a spelling
    /// nor a sound is known (D-473).
    ///
    /// - Parameter pronunciation: An original-language pronunciation.
    /// - Returns: The label.
    public static func nativeLabel(of pronunciation: CardPronunciation) -> String {
        let language = LanguageNames.englishName(of: pronunciation.language)
        return String(
            localized: pronunciation.natives.isEmpty
                ? languageNameText(language) : originalLabel(language))
    }

    /// The spellings and the sounds of a native line, joined by commas: "魏, 韦 (韋), 伟 (偉)",
    /// "高橋 ta̠ka̠ha̠ɕi" (REQ-UI-11, D-474).
    ///
    /// Each spelling is marked with its language, which draws its characters as that language
    /// writes them and has VoiceOver read them in it. The values are dictionary text, placed in
    /// the line and never read as Markdown (REQ-SEC-4).
    ///
    /// - Parameter pronunciation: An original-language pronunciation.
    /// - Returns: The line, empty when only the language is known.
    public static func nativeLine(of pronunciation: CardPronunciation) -> AttributedString {
        let parts = pronunciation.natives.map { form in
            nativeForm(form, language: pronunciation.language)
        }
        guard let first = parts.first else {
            return AttributedString()
        }
        return parts.dropFirst().reduce(first) { line, part in
            placing([line, part]) { commaJoin($0[0], $0[1]) }
        }
    }

    /// What VoiceOver reads of a native line, each an element of its own: a spelling in its own
    /// language, a Chinese one's traditional form after it, and "IPA, ta̠ka̠ha̠ɕi" for a sound
    /// (REQ-A11Y-1).
    ///
    /// A spelling is marked with the language that the visible line marks it with, a Chinese one
    /// as simplified and its traditional form as traditional (D-474), so that the voice reads
    /// each as its characters are drawn. Two elements can be equal, such as two forms' sounds.
    ///
    /// - Parameter pronunciation: An original-language pronunciation.
    /// - Returns: The texts, in order.
    public static func spokenNativeParts(of pronunciation: CardPronunciation)
        -> [AttributedString]
    {
        pronunciation.natives.flatMap { form in
            var parts: [AttributedString] = []
            if let spelling = form.spelling {
                parts.append(
                    spoken(spelling.text, language: spellingLanguage(of: pronunciation.language)))
                if let other = spelling.traditional {
                    parts.append(spoken(other, language: traditional))
                }
            }
            if !form.ipa.isEmpty {
                parts.append(AttributedString(spokenIPA(form.ipa)))
            }
            return parts
        }
    }

    /// One form: its spelling, a traditional one in parentheses after it, and its sound.
    ///
    /// - Parameters:
    ///   - form: The form.
    ///   - language: Its language.
    /// - Returns: The text.
    private static func nativeForm(_ form: NativeForm, language: LanguageTag) -> AttributedString {
        var sound = AttributedString(form.ipa)
        sound[NativePartAttribute.self] = .sound
        guard let spelling = form.spelling else {
            return sound
        }
        var text = native(spelling.text, language: spellingLanguage(of: language))
        if let other = spelling.traditional {
            text = placing([text, native(other, language: traditional)]) { texts in
                explainedUse(texts[0], texts[1])
            }
        }
        return form.ipa.isEmpty ? text : placing([text, sound]) { nativeSoundText($0[0], $0[1]) }
    }

    /// The language that marks a native spelling: a Chinese one is in simplified characters where
    /// its traditional form is given too (D-474), any other in its own language.
    ///
    /// - Parameter language: The pronunciation's language.
    /// - Returns: The language's code.
    private static func spellingLanguage(of language: LanguageTag) -> String {
        language.languageSubtag == chinese ? simplified : language.code
    }

    /// A native spelling as VoiceOver reads it, marked with its language.
    ///
    /// - Parameters:
    ///   - text: The spelling.
    ///   - language: The language's code.
    /// - Returns: The text.
    private static func spoken(_ text: String, language: String) -> AttributedString {
        var marked = AttributedString(text)
        marked.languageIdentifier = language
        return marked
    }

    /// A native spelling, marked with its language and kept in its place.
    ///
    /// - Parameters:
    ///   - text: The spelling.
    ///   - language: The language's code.
    /// - Returns: The text.
    private static func native(_ text: String, language: String) -> AttributedString {
        var marked = AttributedString(isolates.open + text + isolates.close)
        marked.languageIdentifier = language
        marked[NativePartAttribute.self] = .spelling
        return marked
    }

    /// A pattern of the String Catalog with marked texts in the places of its values.
    ///
    /// - Parameters:
    ///   - values: The texts.
    ///   - sentence: Makes the pattern from marks in their places.
    /// - Returns: The filled pattern.
    private static func placing(
        _ values: [AttributedString], sentence: ([String]) -> LocalizedStringResource
    ) -> AttributedString {
        marking(values.map { String($0.characters) }, sentence: sentence) { index, value in
            value = values[index]
        }
    }
}
