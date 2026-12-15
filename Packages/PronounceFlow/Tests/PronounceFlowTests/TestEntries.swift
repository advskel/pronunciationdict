import PronounceKit
import PronounceStore
import Testing

/// Entries and sources made in the tests.
internal enum TestEntries {
    /// A confidence for made pronunciations; the cards never show it (D-36).
    private static let confidence = 0.9

    /// The codes and names of the sources, in rank order (P-SRC).
    private static let codesAndNames = [
        ("override", "Override list"), ("wikipedia", "Wikipedia"),
        ("misaki_gold", "Misaki (gold)"), ("misaki_silver", "Misaki (silver)"),
        ("amepd", "AmEPD"), ("cmudict", "CMUdict"), ("generated", "AI answers"),
    ]

    /// Sources in rank order, as the dictionary's `source` table gives them.
    internal static let sources = codesAndNames.indices.map(source(at:))

    /// The source at a place in `codesAndNames`.
    ///
    /// - Parameter index: The place, from 0.
    /// - Returns: The source, ranked from 1.
    private static func source(at index: Int) -> DictionarySource {
        DictionarySource(
            code: SourceCode(rawValue: codesAndNames[index].0),
            name: codesAndNames[index].1,
            rank: index + 1,
            license: "",
            url: "",
            version: "",
            credit: ""
        )
    }

    /// Makes an American English pronunciation labeled `common`, with no note.
    ///
    /// - Parameters:
    ///   - ipa: The IPA.
    ///   - sources: The source codes.
    /// - Returns: The pronunciation.
    /// - Throws: `EntryError` if it breaks a rule.
    internal static func american(_ ipa: String, _ sources: [String]) throws -> Pronunciation {
        try american(ipa, sources, label: .common, note: nil)
    }

    /// Makes an American English pronunciation.
    ///
    /// - Parameters:
    ///   - ipa: The IPA.
    ///   - sources: The source codes.
    ///   - label: The label.
    ///   - note: The note, if any.
    /// - Returns: The pronunciation.
    /// - Throws: `EntryError` if it breaks a rule.
    internal static func american(
        _ ipa: String,
        _ sources: [String],
        label: PronunciationLabel,
        note: String?
    ) throws -> Pronunciation {
        try Pronunciation(
            ipa: ipa,
            language: .americanEnglish,
            label: label,
            sources: sources.map(SourceCode.init(rawValue:)),
            confidence: confidence,
            note: note
        )
    }

    /// Makes an original-language pronunciation, labeled `original` (REQ-ENT-7).
    ///
    /// - Parameters:
    ///   - ipa: The IPA, in its stored form (`03` §6).
    ///   - code: The language's code.
    ///   - note: The note, if any.
    /// - Returns: The pronunciation.
    /// - Throws: `EntryError` if it breaks a rule, or an error if the code is not a language tag.
    internal static func original(_ ipa: String, _ code: String, note: String?) throws
        -> Pronunciation
    {
        try Pronunciation(
            ipa: ipa,
            language: try #require(LanguageTag(code)),
            label: .original,
            sources: [SourceCode(rawValue: "wikipedia")],
            confidence: confidence,
            note: note
        )
    }

    /// Makes a `word` or `name` entry, with no context or detail.
    ///
    /// - Parameters:
    ///   - spelling: The spelling.
    ///   - kind: The kind.
    ///   - pronunciations: The pronunciations.
    /// - Returns: The entry.
    /// - Throws: `EntryError` if it breaks a rule.
    internal static func entry(
        _ spelling: String,
        _ kind: EntryKind,
        _ pronunciations: [Pronunciation]
    ) throws -> Entry {
        try Entry(spelling: spelling, kind: kind, pronunciations: pronunciations)
    }

    /// Makes an entry with its context and detail.
    ///
    /// - Parameters:
    ///   - spelling: The spelling.
    ///   - kind: The kind.
    ///   - pronunciations: The pronunciations.
    ///   - context: The context.
    ///   - detail: The detail, if any.
    /// - Returns: The entry.
    /// - Throws: `EntryError` if it breaks a rule.
    internal static func entry(
        _ spelling: String,
        _ kind: EntryKind,
        _ pronunciations: [Pronunciation],
        context: String,
        detail: String?
    ) throws -> Entry {
        try Entry(
            spelling: spelling,
            kind: kind,
            pronunciations: pronunciations,
            context: context,
            detail: detail
        )
    }
}
