import Foundation

/// Reads one line of the record format into a checked record (REQ-REC-1, REQ-REC-3).
///
/// A line is first checked to be exactly one JSON object (`RecordSyntax`), then decoded with
/// Foundation's JSON reader, which keeps the first copy of a key written twice (D-87), and then
/// checked against the rules. The three steps run as one: no caller can change a field between
/// them yet (R1-19).
public enum RecordReader {
    /// Reads a line.
    ///
    /// A key written twice keeps its first value, as Foundation's JSON reader does (D-87).
    ///
    /// - Parameters:
    ///   - line: One line, without its newline.
    ///   - isFromOverrideList: Whether the line is from the override list (REQ-IPA-10).
    /// - Returns: The record.
    /// - Throws: `RecordError` naming the field and the rule it breaks.
    public static func read(_ line: String, isFromOverrideList: Bool = false)
        throws(RecordError) -> Record
    {
        guard !line.allSatisfy(\.isWhitespace) else {
            throw RecordError(field: "", problem: .blankLine)
        }
        guard RecordSyntax.isOneObject(line) else {
            throw RecordError(field: "", problem: .notOneObject)
        }
        let fields: RecordLine
        do {
            fields = try JSONDecoder().decode(RecordLine.self, from: Data(line.utf8))
        } catch let error as RecordError {
            throw error
        } catch {
            throw RecordError(field: "", problem: .notOneObject)
        }
        return try record(from: fields, isFromOverrideList: isFromOverrideList)
    }

    /// Turns decoded fields into a checked record.
    ///
    /// - Parameters:
    ///   - fields: The fields as JSON gave them.
    ///   - isFromOverrideList: Whether the line is from the override list.
    /// - Returns: The record.
    /// - Throws: `RecordError` naming the field and the rule it breaks.
    private static func record(from fields: RecordLine, isFromOverrideList: Bool)
        throws(RecordError) -> Record
    {
        guard let kind = EntryKind(code: fields.kind) else {
            throw RecordError(field: "kind", problem: .unknownKind(fields.kind))
        }
        var pronunciations: [RecordPronunciation] = []
        for (index, pron) in fields.prons.enumerated() {
            pronunciations.append(try pronunciation(from: pron, field: "prons[\(index)]"))
        }
        return try Record(
            spelling: fields.spelling,
            kind: kind,
            pronunciations: pronunciations,
            context: fields.context ?? "",
            detail: fields.detail,
            reference: fields.ref,
            isFromOverrideList: isFromOverrideList
        )
    }

    /// Turns the decoded fields of one pronunciation into its values.
    ///
    /// - Parameters:
    ///   - fields: The fields as JSON gave them.
    ///   - field: Where it stands, such as `prons[0]`.
    /// - Returns: The pronunciation, to be checked by the record.
    /// - Throws: `RecordError` for an unknown language, label, or tag, or a traditional form
    ///   without a spelling.
    private static func pronunciation(from fields: RecordLinePronunciation, field: String)
        throws(RecordError) -> RecordPronunciation
    {
        var language = LanguageTag.americanEnglish
        if let lang = fields.lang {
            guard let tag = LanguageTag(lang) else {
                throw RecordError(field: field + ".lang", problem: .malformedLanguage(lang))
            }
            language = tag
        }
        var label: PronunciationLabel?
        if let code = fields.label {
            guard let named = PronunciationLabel(code: code) else {
                throw RecordError(field: field + ".label", problem: .labelNotAllowed(code))
            }
            label = named
        }
        var tags: [PronunciationTag] = []
        for (index, code) in fields.tags.enumerated() {
            guard let tag = PronunciationTag(code: code) else {
                throw RecordError(field: "\(field).tags[\(index)]", problem: .unknownTag(code))
            }
            tags.append(tag)
        }
        guard fields.traditional == nil || fields.written != nil else {
            throw RecordError(
                field: field + ".traditional", problem: .entry(.invalidNativeForm("traditional")))
        }
        return RecordPronunciation(
            ipa: fields.ipa,
            language: language,
            label: label,
            tags: tags,
            reviewed: fields.reviewed,
            written: fields.written.map { NativeSpelling($0, traditional: fields.traditional) }
        )
    }
}
