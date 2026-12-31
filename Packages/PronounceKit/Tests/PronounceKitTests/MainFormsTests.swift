import Testing

@testable import PronounceKit

/// Tests of the forms that the lookup builds from a word with several main sounds (REQ-WF-11,
/// D-541).
internal struct MainFormsTests {
    /// A word's entry.
    ///
    /// - Parameters:
    ///   - spelling: The spelling.
    ///   - main: The sounds labeled `common`.
    ///   - others: The other sounds.
    ///   - sense: The parts of speech; none for a word not split by them.
    /// - Returns: The entry.
    /// - Throws: `EntryError` for a broken rule.
    private static func word(
        _ spelling: String, _ main: [String], _ others: [String], sense: [PronunciationTag]
    ) throws -> Entry {
        let labeled =
            main.map { (ipa: $0, label: PronunciationLabel.common) }
            + others.map { (ipa: $0, label: PronunciationLabel.also) }
        return try Entry(
            spelling: spelling,
            kind: .word,
            pronunciations: labeled.map { sound in
                try Pronunciation(
                    ipa: sound.ipa,
                    language: .americanEnglish,
                    label: sound.label,
                    sources: [.wikipedia],
                    confidence: 0.9
                )
            },
            sense: sense
        )
    }

    /// The sounds of an entry with their labels.
    ///
    /// - Parameter entry: The entry, if there is one.
    /// - Returns: The texts.
    private static func sounds(_ entry: Entry?) -> [String] {
        entry?.pronunciations.map { "\($0.ipa) \($0.label.code)" } ?? []
    }

    @Test
    internal func `REQ-WF-11 an inflection has every main sound of its base`() throws {
        let pecan = try Self.word(
            "pecan", ["piˈkɑn", "pəˈkɑn", "ˈpikæn"], ["ˈpɪkæn"], sense: [])
        let pecans = WordForms.inflection(spelling: "pecans", base: pecan, ending: .plural)
        #expect(
            Self.sounds(pecans) == [
                "piˈkɑnz derived main", "pəˈkɑnz derived main", "ˈpikænz derived main",
            ])
        #expect(pecans.map(WordForms.builtFrom) == ["pecan"])
    }

    @Test
    internal func `REQ-WF-11 a form of a split word has the first sense's main sounds`() throws {
        let entries = [
            try Self.word("envelope", ["ˈɛnvəˌloʊp", "ˈɑnvəˌloʊp"], [], sense: [.noun]),
            try Self.word("envelope", ["ɛnˈvɛləp"], [], sense: [.verb]),
        ]
        let bases = InflectionBase.candidates(of: "envelopes").map { base in
            (base: base, entries: base.text == "envelope" ? entries : [])
        }
        let built = WordForms.inflection(
            of: "envelopes", bases: bases, skippingGeneratedOnly: false)
        #expect(
            Self.sounds(built.entry) == [
                "ˈɛnvəˌloʊps derived main", "ˈɑnvəˌloʊps derived main",
            ])
        #expect(built.entry?.pronunciations.map(\.note) == ["noun", "noun"])
    }

    @Test
    internal func `REQ-WF-11 a phrase and a compound have one sound for each way`() throws {
        let caramel = try Self.word("caramel", ["ˈkɛɹəməl", "ˈkɑɹməl"], [], sense: [])
        let sauce = try Self.word("sauce", ["sɔs"], ["sɑs"], sense: [])
        let phrase = WordForms.name(
            spelling: "caramel sauce", parts: [.word(caramel), .word(sauce)])
        #expect(
            Self.sounds(phrase) == [
                "ˈkɛɹəməl ˈsɔs derived main", "ˈkɑɹməl ˈsɔs derived main",
            ])
        let compound = WordForms.compound(
            spelling: "caramelsauce", first: caramel, second: sauce)
        #expect(
            Self.sounds(compound) == [
                "ˈkɛɹəməlˌsɔs derived main", "ˈkɑɹməlˌsɔs derived main",
            ])
    }

    @Test
    internal func `P-WF-8 with more ways than four each word has its first sound`() throws {
        let caramel = try Self.word("caramel", ["ˈkɛɹəməl", "ˈkɑɹməl"], [], sense: [])
        let pecan = try Self.word(
            "pecan", ["piˈkɑn", "pəˈkɑn", "ˈpikæn"], [], sense: [])
        let phrase = WordForms.name(
            spelling: "caramel pecan", parts: [.word(caramel), .word(pecan)])
        #expect(Self.sounds(phrase) == ["ˈkɛɹəməl piˈkɑn derived"])
        let twice = WordForms.name(
            spelling: "caramel caramel", parts: [.word(caramel), .word(caramel)])
        #expect(twice?.pronunciations.count == 4)
    }
}
