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
    /// empty; for a `word` or `name`, empty or an article's title (REQ-ENT-2, D-395, D-415).
    public let context: String

    /// One line shown under the context, if any.
    public let detail: String?

    /// Whether the AI pass wrote the detail, which the screens then mark (REQ-ENT-1, D-406);
    /// false without a detail.
    public let isDetailFromAI: Bool

    /// The parts of speech that go with the entry's sounds, the main one first, when a `word` is
    /// said otherwise as another (REQ-ENT-1, REQ-ENT-5, D-430); empty for any other entry.
    public let sense: [PronunciationTag]

    /// The pronunciations, in display order, at least one (REQ-ENT-3).
    public let pronunciations: [Pronunciation]

    /// Whether the entry stands for its spelling alone: it has no context, or is a `fiction`
    /// entry, whose context is only its series (REQ-ENT-9).
    ///
    /// The lookup builds plurals, possessives, compounds, and phrases from plain entries only
    /// (`07` §3, D-398).
    public var isPlain: Bool { context.isEmpty || kind == .fiction }

    /// Whether the entry says no more than its kind: a place, a person, a brand, or another thing,
    /// without a context or a detail (D-427, D-428).
    public var isBare: Bool {
        kind.allowsContext && kind != .fiction && context.isEmpty && detail == nil
    }

    /// Whether the entry is no more than the possessive of one word, such as CMUdict's *months'*,
    /// which shares the word's search key because the key drops the apostrophe (REQ-FLOW-10).
    ///
    /// A contraction (P-MRG-1), an entry with a context, such as *Job's* of Job's tears, and a
    /// brand whose name is written so, such as *Wendy's* (D-410), are more.
    public var isBarePossessive: Bool {
        guard context.isEmpty, SpellingKeys.isPossessive(spelling),
            !SpellingKeys.isContraction(spelling), !spelling.contains(where: \.isWhitespace)
        else {
            return false
        }
        return kind != .brand || !SpellingKeys.endsInPossessive(spelling)
    }

    /// Whether only the AI answers and the table of pinyin syllables give the entry an American
    /// pronunciation: none of its `en-US` pronunciations has another source, so one with only AI
    /// answers and a Wiktionary original counts (D-351, D-353, D-485).
    public var isGeneratedOnly: Bool {
        !pronunciations.contains { pronunciation in
            pronunciation.language.isAmericanEnglish
                && pronunciation.sources.contains { $0 != .generated && $0 != .pinyin }
        }
    }

    /// The entry's American pronunciation from the table of pinyin syllables, which makes it a
    /// Chinese name (REQ-WF-7, D-488), if it is a plain `name` with one.
    public var pinyinPronunciation: Pronunciation? {
        guard kind == .name, isPlain else {
            return nil
        }
        return pronunciations.first { pronunciation in
            pronunciation.language.isAmericanEnglish && pronunciation.sources.contains(.pinyin)
        }
    }

    /// Whether the entry is a `name` that only the AI answers give, not the table of pinyin: a rare
    /// name, which gives way to an entry of another kind (REQ-FLOW-3, REQ-FLOW-4, REQ-WF-1).
    public var isNameFromAIAlone: Bool {
        kind == .name && isGeneratedOnly && pinyinPronunciation == nil
    }

    /// Makes an entry, checking the rules of `04` §1 and the text rules of REQ-REC-3, so that the
    /// model refuses what a record refuses (R1-20).
    ///
    /// - Parameters:
    ///   - spelling: The spelling.
    ///   - kind: The kind.
    ///   - pronunciations: The pronunciations in display order.
    ///   - context: The context, empty for a plain entry; for a `word` or a `name`, an article's
    ///     title (REQ-ENT-2, D-415).
    ///   - detail: The detail, if any.
    ///   - isDetailFromAI: Whether the AI pass wrote the detail (D-406).
    ///   - sense: The parts of speech that go with its sounds, for a `word` split by them.
    /// - Throws: `EntryError` for a spelling, context, or detail that breaks a text rule, a
    ///   spelling whose search key is empty, a sense that breaks REQ-ENT-1, no pronunciation
    ///   (REQ-ENT-3), the same pronunciation twice, or a language alone on an entry that is no
    ///   `name` (REQ-ENT-10).
    public init(
        spelling: String,
        kind: EntryKind,
        pronunciations: [Pronunciation],
        context: String = "",
        detail: String? = nil,
        isDetailFromAI: Bool = false,
        sense: [PronunciationTag] = []
    ) throws(EntryError) {
        try Self.check(spelling: spelling)
        if !context.isEmpty {
            try Self.checkText(context, field: "context")
        }
        if let detail {
            try Self.checkText(detail, field: "detail")
        }
        guard Self.isSense(sense), sense.isEmpty || (kind == .word && context.isEmpty) else {
            throw .invalidSense
        }
        guard !pronunciations.isEmpty else {
            throw .noPronunciations
        }
        for (index, pronunciation) in pronunciations.enumerated() {
            let isRepeated = pronunciations[..<index].contains { earlier in
                earlier.ipa == pronunciation.ipa && earlier.language == pronunciation.language
                    && earlier.written == pronunciation.written
            }
            if pronunciation.isLanguageAlone, kind != .name {
                throw .invalidNativeForm("lang")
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
        self.sense = sense
        self.pronunciations = pronunciations
    }

    /// Whether tags can be a sense: at most P-REV-6 parts of speech and verb forms, each once
    /// (REQ-ENT-1).
    ///
    /// - Parameter tags: The tags.
    /// - Returns: True when they can; none can too.
    public static func isSense(_ tags: [PronunciationTag]) -> Bool {
        tags.count <= KitConstants.longestSense && Set(tags).count == tags.count
            && tags.allSatisfy(\.isInSense)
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

    /// Checks that a record's context fits its kind: a `word` and a `name` have none
    /// (REQ-REC-3, D-395).
    ///
    /// Only the category step makes an entry of one with a context (D-415).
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
