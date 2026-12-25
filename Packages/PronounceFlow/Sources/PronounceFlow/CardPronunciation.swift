import PronounceKit

/// One pronunciation as a card shows it (REQ-UI-11, REQ-UI-12).
public struct CardPronunciation: Sendable, Hashable {
    /// What the pronunciation is (P-ENT-2).
    public let label: PronunciationLabel

    /// The IPA, without slashes (REQ-ENT-4); for another language, the first sound known, or
    /// empty.
    public let ipa: String

    /// The native spellings and sounds of an original-language pronunciation (REQ-UI-11, D-472);
    /// empty for American English, and where only the language is known.
    public let natives: [NativeForm]

    /// The respelling, made here and never stored (REQ-ENT-8), with the letters that have a line
    /// under them (REQ-UI-11, D-443); nil for another language.
    public let respelling: Respelling?

    /// The pronunciation in its American form, which the Listen button speaks through its
    /// speech form (REQ-UI-22, REQ-SPK-3); nil for another language, which is never spoken
    /// (D-334).
    public let americanIPA: AmericanIPA?

    /// The pronunciation's language (REQ-ENT-3).
    public let language: LanguageTag

    /// The English name of an original-language pronunciation's language (D-129); nil for
    /// American English.
    public var languageName: String? {
        language.isAmericanEnglish ? nil : LanguageNames.englishName(of: language)
    }

    /// What names the meanings that have the sound, when the card's first meaning has not, or that
    /// give it its label `local` or `self` (REQ-UI-11, D-422, D-430); empty for the card's own.
    public let whose: [String]

    /// The note, shown only for American English (REQ-UI-11).
    public let note: String?

    /// The sources, in rank order (P-SRC).
    public let sources: [SourceCode]

    /// The sources' names, in the same order (REQ-UI-12, D-130).
    public let sourceNames: [String]

    /// The sources' own references, such as Wikipedia article titles (REQ-DB-10).
    public let references: [SourceReference]

    /// The Wikipedia articles that give the pronunciation, by title, for the card's links
    /// (REQ-UI-13, D-159).
    public var wikipediaArticles: [WikipediaArticle] {
        references.filter { $0.source == .wikipedia }.map { reference in
            WikipediaArticle(title: reference.text)
        }
    }

    /// The marks added to the source names (REQ-UI-12, D-126).
    public let flags: [PronunciationFlag]

    /// Makes a card's pronunciation.
    ///
    /// - Parameters:
    ///   - label: The label.
    ///   - ipa: The IPA.
    ///   - respelling: The respelling, or nil.
    ///   - americanIPA: The pronunciation in its American form, or nil.
    ///   - language: The language.
    ///   - note: The note, or nil.
    ///   - sources: The sources.
    ///   - sourceNames: The sources' names.
    ///   - references: The references.
    ///   - flags: The marks.
    ///   - whose: What names the meanings that have it, when the first has not.
    ///   - natives: The native spellings and sounds of another language.
    public init(
        label: PronunciationLabel,
        ipa: String,
        respelling: Respelling?,
        americanIPA: AmericanIPA?,
        language: LanguageTag,
        note: String?,
        sources: [SourceCode],
        sourceNames: [String],
        references: [SourceReference],
        flags: [PronunciationFlag],
        whose: [String] = [],
        natives: [NativeForm] = []
    ) {
        self.label = label
        self.ipa = ipa
        self.natives = natives
        self.respelling = respelling
        self.americanIPA = americanIPA
        self.language = language
        self.whose = whose
        self.note = note
        self.sources = sources
        self.sourceNames = sourceNames
        self.references = references
        self.flags = flags
    }
}
