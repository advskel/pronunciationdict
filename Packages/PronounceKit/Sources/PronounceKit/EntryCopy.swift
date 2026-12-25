import Foundation

/// The JSON form of a favorite's copy: every field of each entry and of each pronunciation, so a
/// favorite still shows as its card did after the dictionary changes (REQ-USR-2, D-251).
///
/// It is not a record (`04` §2), which cannot hold most labels, the notes, or the sources. Reading
/// a copy runs the entry model's own checks, so a damaged copy is refused, never shown wrong.
public enum EntryCopy {
    /// One entry as JSON.
    private struct EntryForm: Codable {
        /// The spelling.
        let spelling: String

        /// The kind's code (P-ENT-1).
        let kind: String

        /// The context.
        let context: String

        /// The detail, if any.
        let detail: String?

        /// `writtenByAI` when the AI pass wrote the detail (D-406); absent otherwise, as in the
        /// copies made before it.
        let detailBy: String?

        /// The sense (REQ-ENT-1, D-430); absent for an entry without one, as in the copies made
        /// before there were any.
        let sense: String?

        /// The pronunciations, in display order.
        let prons: [PronunciationForm]
    }

    /// One pronunciation as JSON.
    private struct PronunciationForm: Codable {
        /// The IPA.
        let ipa: String

        /// The native spelling (REQ-ENT-10), if any; absent in the copies made before there were
        /// any.
        let written: String?

        /// The native spelling in traditional characters, if any.
        let traditional: String?

        /// The language's code.
        let lang: String

        /// The label's code (P-ENT-2).
        let label: String

        /// The note, if any.
        let note: String?

        /// The sources' codes, in order.
        let sources: [String]

        /// The sources' references.
        let refs: [ReferenceForm]

        /// The confidence.
        let confidence: Double

        /// Whether a person has checked it.
        let reviewed: Bool

        /// Whether it keeps the vowel before ɹ (REQ-IPA-10, D-243).
        let keepsVowelsBeforeR: Bool
    }

    /// One reference as JSON.
    private struct ReferenceForm: Codable {
        /// The source's code.
        let source: String

        /// The reference's text.
        let text: String
    }

    /// What `detailBy` says of a detail the AI pass wrote (D-406).
    private static let writtenByAI = "ai"

    /// Writes entries as JSON, with its keys in a fixed order.
    ///
    /// - Parameter entries: The entries of a card, each with only the pronunciations it shows
    ///   (REQ-USR-2).
    /// - Returns: The JSON text.
    public static func text(of entries: [Entry]) -> String {
        let forms = entries.map { entry in
            EntryForm(
                spelling: entry.spelling,
                kind: entry.kind.code,
                context: entry.context,
                detail: entry.detail,
                detailBy: entry.isDetailFromAI ? writtenByAI : nil,
                sense: PronunciationTag.text(of: entry.sense),
                prons: entry.pronunciations.map(form(of:))
            )
        }
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        // Plain structs of strings, numbers, and Booleans always encode.
        let data = (try? encoder.encode(forms)) ?? Data()
        // JSONEncoder writes UTF-8, so the text is always there.
        return String(bytes: data, encoding: .utf8) ?? ""
    }

    /// Reads entries from their JSON, checking each as the entry model does (REQ-ENT).
    ///
    /// - Parameter text: The JSON text.
    /// - Returns: The entries, at least one.
    /// - Throws: `EntryCopyError` for text that is not such JSON, a code that names nothing, or an
    ///   entry or a pronunciation that breaks a rule of `04` §1.
    public static func entries(from text: String) throws(EntryCopyError) -> [Entry] {
        let forms: [EntryForm]
        do {
            forms = try JSONDecoder().decode([EntryForm].self, from: Data(text.utf8))
        } catch {
            throw .notACopy
        }
        guard !forms.isEmpty else {
            throw .notACopy
        }
        var entries: [Entry] = []
        for form in forms {
            entries.append(try entry(from: form))
        }
        return entries
    }

    /// The JSON form of a pronunciation.
    ///
    /// - Parameter pronunciation: The pronunciation.
    /// - Returns: Its form.
    private static func form(of pronunciation: Pronunciation) -> PronunciationForm {
        PronunciationForm(
            ipa: pronunciation.ipa,
            written: pronunciation.written?.text,
            traditional: pronunciation.written?.traditional,
            lang: pronunciation.language.code,
            label: pronunciation.label.code,
            note: pronunciation.note,
            sources: pronunciation.sources.map(\.rawValue),
            refs: pronunciation.references.map { reference in
                ReferenceForm(source: reference.source.rawValue, text: reference.text)
            },
            confidence: pronunciation.confidence,
            reviewed: pronunciation.reviewed,
            keepsVowelsBeforeR: pronunciation.keepsVowelsBeforeR
        )
    }

    /// Makes an entry from its form.
    ///
    /// - Parameter form: The form.
    /// - Returns: The entry.
    /// - Throws: `EntryCopyError` for a code that names nothing or a broken rule.
    private static func entry(from form: EntryForm) throws(EntryCopyError) -> Entry {
        guard let kind = EntryKind(code: form.kind) else {
            throw .unknownCode(form.kind)
        }
        var pronunciations: [Pronunciation] = []
        for pronunciationForm in form.prons {
            pronunciations.append(try pronunciation(from: pronunciationForm))
        }
        do {
            return try Entry(
                spelling: form.spelling,
                kind: kind,
                pronunciations: pronunciations,
                context: form.context,
                detail: form.detail,
                isDetailFromAI: form.detailBy == writtenByAI,
                sense: PronunciationTag.tags(from: form.sense)
            )
        } catch {
            throw .invalid(error)
        }
    }

    /// Makes a pronunciation from its form.
    ///
    /// - Parameter form: The form.
    /// - Returns: The pronunciation.
    /// - Throws: `EntryCopyError` for a code that names nothing or a broken rule.
    private static func pronunciation(from form: PronunciationForm) throws(EntryCopyError)
        -> Pronunciation
    {
        guard let language = LanguageTag(form.lang) else {
            throw .unknownCode(form.lang)
        }
        guard let label = PronunciationLabel(code: form.label) else {
            throw .unknownCode(form.label)
        }
        do {
            return try Pronunciation(
                ipa: form.ipa,
                language: language,
                label: label,
                sources: form.sources.map(SourceCode.init(rawValue:)),
                confidence: form.confidence,
                note: form.note,
                reviewed: form.reviewed,
                references: form.refs.map { reference in
                    SourceReference(
                        source: SourceCode(rawValue: reference.source), text: reference.text)
                },
                written: form.written.map { text in
                    NativeSpelling(text, traditional: form.traditional)
                },
                builtFromKeptVowels: form.keepsVowelsBeforeR
            )
        } catch {
            throw .invalid(error)
        }
    }
}
