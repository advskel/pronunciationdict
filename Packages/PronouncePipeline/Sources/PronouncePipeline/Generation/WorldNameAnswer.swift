import Foundation
import PronounceFlow
import PronounceKit

/// An answer of the list `world-names`, whose native form is checked apart from its American one: a
/// piece of it that breaks a rule is left out, and the rest of the answer stays (REQ-ANS-3, D-479).
internal enum WorldNameAnswer {
    /// The JSON field of a record's pronunciations.
    private static let pronunciationsField = "prons"

    /// The JSON field of a pronunciation's language.
    private static let languageField = "lang"

    /// The fields to leave out of a native form, in the order in which that is tried: none, the
    /// spelling, the sound, and both.
    private static let leftOut: [Set<String>] = [[], ["written"], ["ipa"], ["written", "ipa"]]

    /// Reads an answer.
    ///
    /// - Parameters:
    ///   - answer: The line.
    ///   - read: Reads a line as every answer is read (`08` §1), giving nil for an invalid one.
    /// - Returns: The record, without the pieces of its native form that break a rule; nil when
    ///   what is left is invalid too.
    internal static func record(_ answer: String, read: @escaping (String) -> Record?) -> Record? {
        guard
            let object = try? JSONSerialization.jsonObject(with: Data(answer.utf8))
                as? [String: Any],
            let pronunciations = object[pronunciationsField] as? [[String: Any]]
        else {
            return nil
        }
        let reading = { (forms: [[String: Any]]) -> Record? in
            let changed = object.merging([pronunciationsField: forms]) { _, new in new }
            return (try? JSONSerialization.data(withJSONObject: changed))
                .flatMap { String(data: $0, encoding: .utf8) }
                .flatMap(read)
                .flatMap(withNativeForms)
        }
        var kept = pronunciations.filter { !isNative($0) }
        guard var record = reading(kept) else {
            return nil
        }
        for native in pronunciations.filter(isNative) {
            for fields in leftOut {
                let form = native.filter { field, _ in !fields.contains(field) }
                if let whole = reading(kept + [form]) {
                    kept.append(form)
                    record = whole
                    break
                }
            }
        }
        return record
    }

    /// Whether a pronunciation is of another language than American English.
    ///
    /// - Parameter pronunciation: The pronunciation's fields.
    /// - Returns: False for one without a language, which is American.
    private static func isNative(_ pronunciation: [String: Any]) -> Bool {
        (pronunciation[languageField] as? String).map { code in
            code != LanguageTag.americanEnglish.code
        } ?? false
    }

    /// A record of `world-names` whose native forms are what REQ-ANS-3 asks: each in a language the
    /// system can name, and written in one of its scripts, in Latin letters only as another way to
    /// write the line's own name.
    ///
    /// Chinese is kept in simplified characters (D-474).
    ///
    /// - Parameter record: The record.
    /// - Returns: The record, or nil when a native form breaks the rule.
    private static func withNativeForms(_ record: Record) -> Record? {
        var pronunciations: [RecordPronunciation] = []
        for pronunciation in record.pronunciations {
            let language = pronunciation.language
            guard !language.isAmericanEnglish else {
                pronunciations.append(pronunciation)
                continue
            }
            guard LanguageNames.knownName(of: language) != nil else {
                return nil
            }
            var written: NativeSpelling?
            if let text = pronunciation.written?.text {
                guard WritingScript.isWritten(text, in: WritingScript.scripts(of: language)),
                    !WritingScript.hasLatin(text)
                        || SpellingKeys.searchKey(text) == SpellingKeys.searchKey(record.spelling)
                else {
                    return nil
                }
                written = NativeSpelling(
                    NativeSpelling.simplified(text, language: language).text)
            }
            pronunciations.append(
                RecordPronunciation(
                    ipa: pronunciation.ipa,
                    language: language,
                    label: pronunciation.label,
                    tags: pronunciation.tags,
                    written: written
                ))
        }
        return try? Record(
            spelling: record.spelling, kind: record.kind, pronunciations: pronunciations)
    }
}
