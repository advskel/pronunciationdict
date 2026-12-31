import Testing

@testable import PronounceKit

/// Tests of a word's sense: the parts of speech its sounds go with (REQ-ENT-1, REQ-ENT-5, D-430),
/// in the entry, its copy, and the forms built from it.
internal struct SenseTests {
    /// An American pronunciation.
    ///
    /// - Parameters:
    ///   - ipa: The IPA.
    ///   - isFirst: Whether it is its entry's first, which is labeled `common`.
    /// - Returns: The pronunciation.
    /// - Throws: `EntryError` for a broken rule.
    private static func sound(_ ipa: String, isFirst: Bool) throws -> Pronunciation {
        try Pronunciation(
            ipa: ipa,
            language: .americanEnglish,
            label: isFirst ? .common : .also,
            sources: [SourceCode(rawValue: "cmudict")],
            confidence: 0.8
        )
    }

    /// A word entry.
    ///
    /// - Parameters:
    ///   - spelling: The spelling.
    ///   - sense: The sense.
    ///   - sounds: The pronunciations.
    /// - Returns: The entry.
    /// - Throws: `EntryError` for a broken rule.
    private static func word(_ spelling: String, _ sense: [PronunciationTag], _ sounds: [String])
        throws -> Entry
    {
        try Entry(
            spelling: spelling,
            kind: .word,
            pronunciations: sounds.map { try sound($0, isFirst: $0 == sounds.first) },
            sense: sense
        )
    }

    /// What step 3 builds.
    ///
    /// - Parameters:
    ///   - query: The query.
    ///   - base: The base's text.
    ///   - entries: The base's entries.
    /// - Returns: The derived entry.
    private static func built(_ query: String, from base: String, _ entries: [Entry]) -> Entry? {
        let bases = InflectionBase.candidates(of: query).map { candidate in
            (base: candidate, entries: candidate.text == base ? entries : [])
        }
        return WordForms.inflection(of: query, bases: bases, skippingGeneratedOnly: false).entry
    }

    @Test
    internal func `REQ-ENT-1 a sense is one to three parts of speech of a word`() throws {
        #expect(try Self.word("affect", [.verb], ["əˈfɛkt"]).sense == [.verb])
        #expect(try Self.word("read", [.verb, .past], ["ɹɛd"]).sense == [.verb, .past])
        let refused: [[PronunciationTag]] = [
            [.usage("metal")], [.stressed], [.noun, .noun], [.noun, .verb, .adjective, .adverb],
        ]
        for sense in refused {
            #expect(throws: EntryError.invalidSense) {
                try Self.word("lead", sense, ["lɛd"])
            }
        }
        // Only a word without a context has one.
        #expect(throws: EntryError.invalidSense) {
            try Entry(
                spelling: "Bow",
                kind: .name,
                pronunciations: [Self.sound("boʊ", isFirst: true)],
                sense: [.noun]
            )
        }
        #expect(throws: EntryError.invalidSense) {
            try Entry(
                spelling: "bow",
                kind: .word,
                pronunciations: [Self.sound("boʊ", isFirst: true)],
                context: "Bow tie",
                sense: [.noun]
            )
        }
    }

    @Test
    internal func `REQ-DB-1 a sense is stored as its codes and read back`() throws {
        #expect(PronunciationTag.text(of: [.verb, .pastParticiple]) == "verb, past participle")
        #expect(PronunciationTag.text(of: []) == nil)
        #expect(
            try PronunciationTag.tags(from: "verb, past participle") == [.verb, .pastParticiple])
        #expect(try PronunciationTag.tags(from: nil).isEmpty)
        #expect(throws: EntryError.invalidSense) {
            try PronunciationTag.tags(from: "verb, metal")
        }
    }

    @Test
    internal func `REQ-USR-2 a copy keeps the sense, and an older copy has none`() throws {
        let entry = try Self.word("affect", [.verb], ["əˈfɛkt"])
        let text = EntryCopy.text(of: [entry])
        #expect(try EntryCopy.entries(from: text) == [entry])
        let older = text.replacing(#","sense":"verb""#, with: "")
        #expect(older != text)
        #expect(try EntryCopy.entries(from: older).first?.sense.isEmpty == true)
        #expect(throws: EntryCopyError.invalid(.invalidSense)) {
            try EntryCopy.entries(
                from: text.replacing(#""sense":"verb""#, with: #""sense":"verbs""#))
        }
    }

    @Test
    internal func `REQ-WF-3 a form comes from the entry whose sense fits its ending`() throws {
        let entries = [
            try Self.word("record", [.noun, .adjective], ["ˈɹɛkɚd", "ˈɹɛkɔɹd"]),
            try Self.word("record", [.verb], ["ɹɪˈkɔɹd"]),
        ]
        let ipas = { (query: String) in
            Self.built(query, from: "record", entries)?.pronunciations.map(\.ipa)
        }
        #expect(ipas("recorded") == ["ɹɪˈkɔɹdɪd"])
        #expect(ipas("recording") == ["ɹɪˈkɔɹdɪŋ"])
        #expect(ipas("record's") == ["ˈɹɛkɚdz", "ˈɹɛkɔɹdz"])
        // "-s" ends both: the first sound of each, with its sense for its note.
        let both = try #require(Self.built("records", from: "record", entries))
        #expect(both.pronunciations.map(\.ipa) == ["ˈɹɛkɚdz", "ɹɪˈkɔɹdz"])
        #expect(both.pronunciations.map(\.note) == ["noun, adjective", "verb"])
        #expect(both.sense.isEmpty)
        // With no sense that fits, every one counts; a word that is not split is used whole.
        let nouns = [
            try Self.word("bass", [.noun], ["bæs"]), try Self.word("bass", [.noun], ["beɪs"]),
        ]
        #expect(Self.built("bassed", from: "bass", nouns)?.pronunciations.count == 2)
        let whole = [try Self.word("walk", [], ["wɔk"])]
        #expect(Self.built("walked", from: "walk", whole)?.pronunciations.map(\.ipa) == ["wɔkt"])
    }

    @Test
    internal func `D-455 no ending is added to a past tense (R7-33)`() throws {
        let entries = [
            try Self.word("preread", [.verb], ["ˌpɹiˈɹid"]),
            try Self.word("preread", [.verb, .past], ["ˌpɹiˈɹɛd"]),
        ]
        let reading = try #require(Self.built("prereading", from: "preread", entries))
        #expect(reading.pronunciations.map(\.ipa) == ["ˌpɹiˈɹidɪŋ"])
        #expect(reading.pronunciations.map(\.note) == [nil])
        #expect(
            Self.built("prereads", from: "preread", entries)?.pronunciations.map(\.ipa)
                == ["ˌpɹiˈɹidz"])
        // Nor to the adjective made of one; a noun beside a past tense takes its own.
        let others = [
            try Self.word("saw", [.verb], ["sɔ"]),
            try Self.word("saw", [.noun, .verb, .past], ["sɑ"]),
            try Self.word("saw", [.verb, .pastParticiple, .adjective], ["soʊ"]),
        ]
        #expect(
            Self.built("saws", from: "saw", others)?.pronunciations.map(\.ipa) == ["sɔz", "sɑz"])
        #expect(Self.built("sawing", from: "saw", others)?.pronunciations.map(\.ipa) == ["ˈsɔ.ɪŋ"])
        #expect(Self.built("saw's", from: "saw", others)?.pronunciations.map(\.ipa) == ["sɑz"])
    }
}
