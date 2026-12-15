import PronounceKit

/// One pronunciation as a card shows it (REQ-UI-11, REQ-UI-12).
public struct CardPronunciation: Sendable, Hashable {
    /// What the pronunciation is (P-ENT-2).
    public let label: PronunciationLabel

    /// The IPA, without slashes (REQ-ENT-4).
    public let ipa: String

    /// The respelling, made here and never stored (REQ-ENT-8); nil for another language.
    public let respelling: String?

    /// The pronunciation's language (REQ-ENT-3).
    public let language: LanguageTag

    /// The English name of an original-language pronunciation's language (D-129); nil for
    /// American English.
    public var languageName: String? {
        language.isAmericanEnglish ? nil : LanguageNames.englishName(of: language)
    }

    /// The note, shown only for American English (REQ-UI-11).
    public let note: String?

    /// The sources, in rank order (P-SRC).
    public let sources: [SourceCode]

    /// The sources' names, in the same order (REQ-UI-12, D-130).
    public let sourceNames: [String]

    /// The sources' own references, such as Wikipedia article titles (REQ-DB-10).
    public let references: [SourceReference]

    /// The marks added to the source names (REQ-UI-12, D-126).
    public let flags: [PronunciationFlag]

    /// Makes a card's pronunciation.
    ///
    /// - Parameters:
    ///   - label: The label.
    ///   - ipa: The IPA.
    ///   - respelling: The respelling, or nil.
    ///   - language: The language.
    ///   - note: The note, or nil.
    ///   - sources: The sources.
    ///   - sourceNames: The sources' names.
    ///   - references: The references.
    ///   - flags: The marks.
    public init(
        label: PronunciationLabel,
        ipa: String,
        respelling: String?,
        language: LanguageTag,
        note: String?,
        sources: [SourceCode],
        sourceNames: [String],
        references: [SourceReference],
        flags: [PronunciationFlag]
    ) {
        self.label = label
        self.ipa = ipa
        self.respelling = respelling
        self.language = language
        self.note = note
        self.sources = sources
        self.sourceNames = sourceNames
        self.references = references
        self.flags = flags
    }
}
