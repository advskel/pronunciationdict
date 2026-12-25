/// One way of saying an entry, as the dictionary and the lookup give it (REQ-ENT-3).
///
/// It holds IPA only, never a respelling (REQ-ENT-8).
public struct Pronunciation: Sendable, Hashable {
    /// The pronunciation in its stored form (REQ-ENT-4); empty for a native form whose sound is
    /// not known (REQ-ENT-10, D-473).
    public let ipa: String

    /// How the pronunciation's language writes the entry, when that is known (REQ-ENT-10, D-472);
    /// nil for American English.
    public let written: NativeSpelling?

    /// `en-US`, or the language of an original-language pronunciation.
    public let language: LanguageTag

    /// What the pronunciation is (P-ENT-2).
    public let label: PronunciationLabel

    /// A part of speech or a meaning, made from the tags (REQ-ENT-5, REQ-MRG-6).
    public let note: String?

    /// Where it came from, at least one.
    public let sources: [SourceCode]

    /// The sources' own references, such as Wikipedia article titles, in order (REQ-ENT-3,
    /// REQ-DB-10, D-92).
    public let references: [SourceReference]

    /// How far it can be trusted, from 0 to 1 (P-CONF).
    public let confidence: Double

    /// False only for an AI answer that nobody has checked.
    public let reviewed: Bool

    /// The American English pronunciation, which the respelling is made from; nil for another
    /// language.
    public let americanIPA: AmericanIPA?

    /// Whether it keeps the vowel its source gives before ɹ (REQ-IPA-10): labeled `local` or
    /// `self`, given by the override list, or built from such a pronunciation (D-243).
    public let keepsVowelsBeforeR: Bool

    /// Whether it says nothing but the entry's language (REQ-ENT-10, D-473): neither a spelling
    /// nor a sound is known.
    public var isLanguageAlone: Bool { ipa.isEmpty && written == nil }

    /// Makes a pronunciation, checking the rules of `04` §1.
    ///
    /// - Parameters:
    ///   - ipa: The pronunciation in its stored form, or empty for a native form without one.
    ///   - language: Its language.
    ///   - label: Its label.
    ///   - sources: Its sources.
    ///   - confidence: Its confidence.
    ///   - note: Its note, if any.
    ///   - reviewed: Whether a person has checked it.
    ///   - references: The sources' own references, each of a source it has (REQ-DB-10).
    ///   - written: How its language writes the entry, if known.
    ///   - builtFromKeptVowels: Whether it was built from a pronunciation that keeps the vowel
    ///     before ɹ, so that it keeps it too (D-243).
    /// - Throws: `EntryError` when it breaks a rule: a language that is no original language
    ///   (D-151), IPA not valid in its form (REQ-ENT-4, REQ-IPA-10), a label that contradicts its
    ///   language (REQ-ENT-7), a native spelling that breaks
    ///   REQ-ENT-10, no source or a source twice, a confidence outside 0 to 1, or a
    ///   reference that breaks a text rule, is repeated, or is of another source (R1-20).
    public init(
        ipa: String,
        language: LanguageTag,
        label: PronunciationLabel,
        sources: [SourceCode],
        confidence: Double,
        note: String? = nil,
        reviewed: Bool = true,
        references: [SourceReference] = [],
        written: NativeSpelling? = nil,
        builtFromKeptVowels: Bool = false
    ) throws(EntryError) {
        try PronunciationCheck.language(language)
        try PronunciationCheck.label(label, language: language)
        try written?.check(language: language)
        guard !sources.isEmpty else {
            throw .noSources
        }
        for (index, source) in sources.enumerated() where sources[..<index].contains(source) {
            throw .repeatedSource(source)
        }
        guard (0...1).contains(confidence) else {
            throw .confidenceOutOfRange(confidence)
        }
        try PronunciationCheck.references(references, sources: sources)
        let keepsVowels =
            label.keepsVowelsBeforeR || sources.contains(.override) || builtFromKeptVowels
        self.americanIPA = try PronunciationCheck.ipa(
            ipa, language: language, keepsVowelsBeforeR: keepsVowels)
        self.ipa = ipa
        self.written = written
        self.language = language
        self.label = label
        self.note = note
        self.sources = sources
        self.confidence = confidence
        self.reviewed = reviewed
        self.references = references.sorted()
        self.keepsVowelsBeforeR = keepsVowels
    }
}
