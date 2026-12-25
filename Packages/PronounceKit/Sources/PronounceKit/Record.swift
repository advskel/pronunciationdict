/// The form of an entry that tools exchange, one JSON object a line (`04` §2).
///
/// The override list, importer output, bulk AI answers, model answers, and test fixtures use it.
/// A record is checked when it is made: one that breaks a rule of `04` §1 or of REQ-REC-3 is
/// rejected, never repaired (REQ-REC-1).
public struct Record: Sendable, Hashable {
    /// The spelling as displayed.
    public let spelling: String

    /// The kind (P-ENT-1).
    public let kind: EntryKind

    /// The context; empty for a `word` or `name`, and required for a `place`, `person`,
    /// `organization`, or `topic` (`04` §2).
    public let context: String

    /// One line shown under the context, if any.
    public let detail: String?

    /// The source's own reference for every pronunciation of the record, such as a Wikipedia
    /// article's title, if any (REQ-DB-10, D-158).
    public let reference: String?

    /// The pronunciations, at least one (REQ-ENT-3).
    public let pronunciations: [RecordPronunciation]

    /// Makes a record, checking the rules of `04` §1 and of REQ-REC-3.
    ///
    /// - Parameters:
    ///   - spelling: The spelling.
    ///   - kind: The kind.
    ///   - pronunciations: The pronunciations.
    ///   - context: The context, empty for a `word` or `name`.
    ///   - detail: The detail, if any.
    ///   - reference: The source's own reference for every pronunciation, if any (D-158).
    ///   - isFromOverrideList: Whether the record is a line of the override list, whose
    ///     pronunciations keep the vowel before ɹ (REQ-IPA-10) and are all reviewed (REQ-ENT-3).
    /// - Throws: `RecordError`, naming the field and the rule it breaks.
    public init(
        spelling: String,
        kind: EntryKind,
        pronunciations: [RecordPronunciation],
        context: String = "",
        detail: String? = nil,
        reference: String? = nil,
        isFromOverrideList: Bool = false
    ) throws(RecordError) {
        do {
            try Entry.check(spelling: spelling)
        } catch {
            throw Self.recordError(error, field: "spelling")
        }
        do {
            try Entry.check(context: context, kind: kind)
        } catch {
            throw RecordError(field: "context", problem: .entry(error))
        }
        if context.isEmpty, kind.needsContextInRecord {
            // `04` §2: a source that names one specific thing says which.
            throw RecordError(field: "context", problem: .entry(.contextRequired))
        }
        if !context.isEmpty {
            try Self.checkText(context, field: "context")
        }
        if let detail {
            try Self.checkText(detail, field: "detail")
        }
        if let reference {
            try Self.checkText(reference, field: "ref")
        }
        guard !pronunciations.isEmpty else {
            throw RecordError(field: "prons", problem: .entry(.noPronunciations))
        }
        for (index, pronunciation) in pronunciations.enumerated() {
            let field = "prons[\(index)]"
            try Self.check(pronunciation, field: field, isFromOverrideList: isFromOverrideList)
            let isRepeated = pronunciations[..<index].contains { earlier in
                earlier.ipa == pronunciation.ipa && earlier.language == pronunciation.language
                    && earlier.written == pronunciation.written
            }
            if pronunciation.ipa.isEmpty, pronunciation.written == nil, kind != .name {
                throw RecordError(field: field, problem: .entry(.invalidNativeForm("lang")))
            }
            if isRepeated {
                let problem = RecordProblem.duplicatePronunciation(pronunciation.ipa)
                throw RecordError(field: field, problem: problem)
            }
        }
        self.spelling = spelling
        self.kind = kind
        self.context = context
        self.detail = detail
        self.reference = reference
        self.pronunciations = pronunciations
    }

    /// Checks text: not empty, no space at either end, no line break or control character
    /// (REQ-REC-3), by the one check entries use too (R1-20).
    ///
    /// - Parameters:
    ///   - text: The text.
    ///   - field: The field it is in.
    /// - Throws: `RecordError` for text that breaks the rule.
    internal static func checkText(_ text: String, field: String) throws(RecordError) {
        do {
            try Entry.checkText(text, field: field)
        } catch {
            throw recordError(error, field: field)
        }
    }

    /// Names an entry's text problem as REQ-REC-3 names it in a record.
    ///
    /// - Parameters:
    ///   - error: The entry's error.
    ///   - field: The field it is in.
    /// - Returns: The record's error for that field.
    private static func recordError(_ error: EntryError, field: String) -> RecordError {
        let problem: RecordProblem =
            switch error {
            case .controlCharacter:
                .controlCharacter

            case .emptySearchKey:
                .emptySearchKey

            case .emptyText:
                .emptyText

            case .paddedText:
                .paddedText

            default:
                .entry(error)
            }
        return RecordError(field: field, problem: problem)
    }

    /// Checks one pronunciation.
    ///
    /// - Parameters:
    ///   - pronunciation: The pronunciation.
    ///   - field: Where it stands, such as `prons[0]`.
    ///   - isFromOverrideList: Whether the record is a line of the override list.
    /// - Throws: `RecordError` for a pronunciation that breaks a rule.
    private static func check(
        _ pronunciation: RecordPronunciation, field: String, isFromOverrideList: Bool
    ) throws(RecordError) {
        if let label = pronunciation.label, !PronunciationLabel.recordLabels.contains(label) {
            throw RecordError(field: field + ".label", problem: .labelNotAllowed(label.code))
        }
        if isFromOverrideList, !pronunciation.reviewed {
            throw RecordError(field: field + ".reviewed", problem: .reviewedFalseInOverride)
        }
        try checkTags(pronunciation.tags, field: field + ".tags")
        do {
            try PronunciationCheck.language(pronunciation.language)
        } catch {
            throw RecordError(field: field + ".lang", problem: .entry(error))
        }
        do {
            try PronunciationCheck.label(pronunciation.label, language: pronunciation.language)
        } catch {
            throw RecordError(field: field + ".label", problem: .entry(error))
        }
        do {
            try pronunciation.written?.check(language: pronunciation.language)
        } catch {
            throw RecordError(field: field + ".written", problem: .entry(error))
        }
        do {
            let keepsVowels =
                isFromOverrideList || pronunciation.label?.keepsVowelsBeforeR == true
            _ = try PronunciationCheck.ipa(
                pronunciation.ipa,
                language: pronunciation.language,
                keepsVowelsBeforeR: keepsVowels
            )
        } catch {
            throw RecordError(field: field + ".ipa", problem: .entry(error))
        }
    }

    /// Checks a pronunciation's tags: no tag twice, and usage text that passes `checkText`.
    ///
    /// - Parameters:
    ///   - tags: The tags.
    ///   - field: The field they are in.
    /// - Throws: `RecordError` for a repeated tag or bad usage text.
    private static func checkTags(_ tags: [PronunciationTag], field: String) throws(RecordError) {
        for (index, tag) in tags.enumerated() {
            if case .usage(let text) = tag {
                try checkText(text, field: "\(field)[\(index)]")
            }
            if tags[..<index].contains(tag) {
                throw RecordError(field: "\(field)[\(index)]", problem: .duplicateTag(tag.code))
            }
        }
    }
}
