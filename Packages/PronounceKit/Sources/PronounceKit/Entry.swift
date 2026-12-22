/// A spelling in a context: one thing the spelling can name (REQ-ENT-1).
///
/// Every step of the lookup returns entries in this one model (REQ-FLOW-8).
public struct Entry: Sendable, Hashable {
    /// The general categories that count as line breaks or control characters (REQ-REC-3), with
    /// the invisible format characters, such as U+200B, that D-164 refuses alike.
    private static let controlCategories: Set<Unicode.GeneralCategory> = [
        .control, .lineSeparator, .paragraphSeparator, .format,
    ]

    /// The spelling as displayed.
    public let spelling: String

    /// What sort of thing the entry is (P-ENT-1).
    public let kind: EntryKind

    /// What the entry refers to (P-ENT-5): one specific thing, a `fiction` entry's series, or
    /// empty; always empty for a `word` or `name` (REQ-ENT-2, D-395).
    public let context: String

    /// One line shown under the context, if any.
    public let detail: String?

    /// Whether the AI pass wrote the detail, which the screens then mark (REQ-ENT-1, D-406);
    /// false without a detail.
    public let isDetailFromAI: Bool

    /// The pronunciations, in display order, at least one (REQ-ENT-3).
    public let pronunciations: [Pronunciation]

    /// Whether the entry stands for its spelling alone: it has no context, or is a `fiction`
    /// entry, whose context is only its series (REQ-ENT-9).
    ///
    /// The lookup builds plurals, possessives, compounds, and phrases from plain entries only
    /// (`07` §3, D-398).
    public var isPlain: Bool { context.isEmpty || kind == .fiction }

    /// Whether only the AI answers give the entry an American pronunciation: none of its `en-US`
    /// pronunciations has a source other than `generated`, so one with only AI answers and a
    /// Wiktionary original counts (D-351, D-353).
    public var isGeneratedOnly: Bool {
        !pronunciations.contains { pronunciation in
            pronunciation.language.isAmericanEnglish
                && pronunciation.sources.contains { $0 != .generated }
        }
    }

    /// Makes an entry, checking the rules of `04` §1 and the text rules of REQ-REC-3, so that the
    /// model refuses what a record refuses (R1-20).
    ///
    /// - Parameters:
    ///   - spelling: The spelling.
    ///   - kind: The kind.
    ///   - pronunciations: The pronunciations in display order.
    ///   - context: The context, empty for a `word` or `name`.
    ///   - detail: The detail, if any.
    ///   - isDetailFromAI: Whether the AI pass wrote the detail (D-406).
    /// - Throws: `EntryError` for a spelling, context, or detail that breaks a text rule, a
    ///   spelling whose search key is empty, a context that does not fit the kind (REQ-ENT-2), no
    ///   pronunciation (REQ-ENT-3), or the same pronunciation twice.
    public init(
        spelling: String,
        kind: EntryKind,
        pronunciations: [Pronunciation],
        context: String = "",
        detail: String? = nil,
        isDetailFromAI: Bool = false
    ) throws(EntryError) {
        try Self.check(spelling: spelling)
        try Self.check(context: context, kind: kind)
        if !context.isEmpty {
            try Self.checkText(context, field: "context")
        }
        if let detail {
            try Self.checkText(detail, field: "detail")
        }
        guard !pronunciations.isEmpty else {
            throw .noPronunciations
        }
        for (index, pronunciation) in pronunciations.enumerated() {
            let isRepeated = pronunciations[..<index].contains { earlier in
                earlier.ipa == pronunciation.ipa && earlier.language == pronunciation.language
            }
            if isRepeated {
                throw .duplicatePronunciation(pronunciation.ipa)
            }
        }
        self.spelling = spelling
        self.kind = kind
        self.context = context
        self.detail = detail
        self.isDetailFromAI = isDetailFromAI && detail != nil
        self.pronunciations = pronunciations
    }

    /// Checks a spelling: text that passes `checkText`, with a search key that is not empty
    /// (REQ-REC-3, REQ-KEY-2).
    ///
    /// - Parameter spelling: The spelling.
    /// - Throws: `EntryError` for text that breaks a rule, or `EntryError.emptySearchKey`.
    internal static func check(spelling: String) throws(EntryError) {
        try checkText(spelling, field: "spelling")
        guard !SpellingKeys.searchKey(spelling).isEmpty else {
            throw .emptySearchKey
        }
    }

    /// Checks that a context fits its kind: a `word` and a `name` have none (REQ-ENT-2, D-395).
    ///
    /// - Parameters:
    ///   - context: The context.
    ///   - kind: The kind.
    /// - Throws: `EntryError.contextNotAllowed`.
    internal static func check(context: String, kind: EntryKind) throws(EntryError) {
        if !kind.allowsContext, !context.isEmpty {
            throw .contextNotAllowed
        }
    }

    /// Checks text: not empty, no space at either end, no line break or control character.
    ///
    /// Records and entries share this one check (REQ-REC-3).
    ///
    /// - Parameters:
    ///   - text: The text.
    ///   - field: The field it is in, which the error names.
    /// - Throws: `EntryError.controlCharacter`, `.emptyText`, or `.paddedText`.
    internal static func checkText(_ text: String, field: String) throws(EntryError) {
        let isControl = { (scalar: Unicode.Scalar) in
            controlCategories.contains(scalar.properties.generalCategory)
        }
        if text.unicodeScalars.contains(where: isControl) {
            throw .controlCharacter(field)
        }
        guard let first = text.first, let last = text.last else {
            throw .emptyText(field)
        }
        if first.isWhitespace || last.isWhitespace {
            throw .paddedText(field)
        }
    }
}
