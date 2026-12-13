/// The form of an entry that tools exchange, one JSON object a line (`04` §2).
///
/// The override list, importer output, bulk AI answers, model answers, and test fixtures use it.
/// A record is checked when it is made: one that breaks a rule of `04` §1 or of REQ-REC-3 is
/// rejected, never repaired (REQ-REC-1).
public struct Record: Sendable, Hashable {
    /// The general categories that count as line breaks or control characters (REQ-REC-3).
    private static let controlCategories: Set<Unicode.GeneralCategory> = [
        .control, .lineSeparator, .paragraphSeparator,
    ]

    /// The spelling as displayed.
    public let spelling: String

    /// The kind (P-ENT-1).
    public let kind: EntryKind

    /// The context; empty for a `word` or `name` (REQ-ENT-2).
    public let context: String

    /// One line shown under the context, if any.
    public let detail: String?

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
    ///   - isFromOverrideList: Whether the record is a line of the override list, whose
    ///     pronunciations keep the vowel before ɹ (REQ-IPA-10) and are all reviewed (REQ-ENT-3).
    /// - Throws: `RecordError`, naming the field and the rule it breaks.
    public init(
        spelling: String,
        kind: EntryKind,
        pronunciations: [RecordPronunciation],
        context: String = "",
        detail: String? = nil,
        isFromOverrideList: Bool = false
    ) throws(RecordError) {
        try Self.checkText(spelling, field: "spelling")
        guard !SpellingKeys.searchKey(spelling).isEmpty else {
            throw RecordError(field: "spelling", problem: .emptySearchKey)
        }
        do {
            try Entry.check(context: context, kind: kind)
        } catch {
            throw RecordError(field: "context", problem: .entry(error))
        }
        if !context.isEmpty {
            try Self.checkText(context, field: "context")
        }
        if let detail {
            try Self.checkText(detail, field: "detail")
        }
        guard !pronunciations.isEmpty else {
            throw RecordError(field: "prons", problem: .entry(.noPronunciations))
        }
        for (index, pronunciation) in pronunciations.enumerated() {
            let field = "prons[\(index)]"
            try Self.check(pronunciation, field: field, isFromOverrideList: isFromOverrideList)
            let isRepeated = pronunciations[..<index].contains { earlier in
                earlier.ipa == pronunciation.ipa && earlier.language == pronunciation.language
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
        self.pronunciations = pronunciations
    }

    /// Checks text: not empty, no space at either end, no line break or control character
    /// (REQ-REC-3).
    ///
    /// - Parameters:
    ///   - text: The text.
    ///   - field: The field it is in.
    /// - Throws: `RecordError` for text that breaks the rule.
    internal static func checkText(_ text: String, field: String) throws(RecordError) {
        let isControl = { (scalar: Unicode.Scalar) in
            controlCategories.contains(scalar.properties.generalCategory)
        }
        if text.unicodeScalars.contains(where: isControl) {
            throw RecordError(field: field, problem: .controlCharacter)
        }
        guard let first = text.first, let last = text.last else {
            throw RecordError(field: field, problem: .emptyText)
        }
        if first.isWhitespace || last.isWhitespace {
            throw RecordError(field: field, problem: .paddedText)
        }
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
            try PronunciationCheck.label(pronunciation.label, language: pronunciation.language)
        } catch {
            throw RecordError(field: field + ".label", problem: .entry(error))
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
