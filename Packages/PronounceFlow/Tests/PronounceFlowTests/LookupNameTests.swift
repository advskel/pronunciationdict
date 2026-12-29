import PronounceKit
import PronounceStore
import Testing

@testable import PronounceFlow

/// Tests of a query of several words without an entry of its own (REQ-FLOW-11 to REQ-FLOW-13,
/// REQ-WF-7 to REQ-WF-9, D-488 to D-491).
@Suite(.timeLimit(.minutes(1)))
internal struct LookupNameTests {
    /// An entry of the stand-in dictionary.
    private struct Word {
        /// Its kind.
        let kind: EntryKind

        /// Its spelling.
        let spelling: String

        /// Its sounds, first to last.
        let sounds: [String]

        /// Makes one.
        ///
        /// - Parameters:
        ///   - kind: Its kind.
        ///   - spelling: Its spelling.
        ///   - sounds: Its sounds.
        init(_ kind: EntryKind, _ spelling: String, _ sounds: [String]) {
            self.kind = kind
            self.spelling = spelling
            self.sounds = sounds
        }
    }

    /// The entries of the stand-in dictionary, by kind, spelling, and sounds; a sound after a plus
    /// sign is the table of pinyin's.
    private static let words = [
        Word(.name, "Liu", ["+ljoʊ", "lu"]), Word(.word, "bang", ["bæŋ"]),
        Word(.name, "Bang", ["+bɑŋ"]),
        Word(.name, "Su", ["+su"]), Word(.name, "Shi", ["+ʃɝ"]), Word(.word, "she", ["ʃi"]),
        Word(.name, "She", ["+ʃʌ"]), Word(.word, "ran", ["ɹæn"]), Word(.name, "Ran", ["+ɹɑn"]),
        Word(.name, "Ben", ["bɛn", "+bʌn"]), Word(.name, "Chen", ["+tʃʌn", "tʃɛn"]),
        Word(.name, "Lin", ["+lɪn"]), Word(.name, "Dan", ["dæn", "+dɑn"]),
        Word(.word, "sushi", ["ˈsuʃi"]),
        Word(.name, "Park", ["pɑɹk"]), Word(.name, "Chan", ["tʃæn"]), Word(.word, "wook", ["wʊk"]),
        Word(.word, "ad", ["æd"]), Word(.word, "add-in", ["ˈæˌdɪn"]), Word(.word, "din", ["dɪn"]),
        Word(.name, "Osman", ["ˈɑsmən"]), Word(.name, "Osmani", ["ɑzˈmɑni"]),
        Word(.word, "of", ["ʌv"]),
        Word(.word, "al", ["æl"]), Word(.name, "Gore", ["ɡɔɹ"]), Word(.word, "le", ["lə"]),
        Word(.name, "Le", ["leɪ"]), Word(.name, "Kim", ["kɪm"]), Word(.word, "mac", ["mæk"]),
        Word(.word, "book", ["bʊk"]), Word(.brand, "MacBook", ["ˈmækˌbʊk"]),
        Word(.word, "ice", ["aɪs"]),
        Word(.word, "crean", ["kɹin"]), Word(.word, "cream", ["kɹim"]),
        Word(.word, "ice cream", ["ˌaɪˈskɹim"]), Word(.word, "new", ["nu"]),
        Word(.name, "Yor", ["jɔɹ"]),
        Word(.place, "New York", ["ˌnu ˈjɔɹk"]), Word(.word, "york", ["jɔɹk"]),
        Word(.name, "John", ["dʒɑn"]), Word(.name, "Kerry", ["ˈkɛɹi"]),
        Word(.name, "John Kerr", ["ˈdʒɑn ˈkɝ"]),
        Word(.word, "final", ["ˈfaɪnəl"]), Word(.word, "fantasy", ["ˈfæntəsi"]),
        Word(.name, "Fantasy", ["ˈfæntəsi"]), Word(.word, "VII", ["ˈsɛvən"]),
        Word(.name, "Nixon", ["ˈnɪksən"]),
    ]

    /// How popular the words of phrases are; any other key is 64.
    private static let popularity = [
        "crean": 30, "cream": 130, "yor": 20, "york": 180, "nixon": 120, "zhenyu": 70,
    ]

    /// The stand-in dictionary.
    ///
    /// - Parameter fullText: What its full-text read gives.
    /// - Returns: The reader.
    /// - Throws: `EntryError` for a broken rule.
    private static func reader(fullText: [Entry]) throws -> StubReader {
        var entries: [String: [Entry]] = [:]
        for word in words {
            let sounds = try word.sounds.map { sound in
                try TestEntries.american(
                    sound.replacing("+", with: ""), [sound.hasPrefix("+") ? "pinyin" : "cmudict"])
            }
            entries[SpellingKeys.searchKey(word.spelling), default: []].append(
                try TestEntries.entry(word.spelling, word.kind, sounds))
        }
        entries["zhenyu"] = [
            try TestEntries.entry(
                "Zhenyu", .name, [TestEntries.american("ˌdʒʌnˈju", ["pinyin"])])
        ]
        let keys = entries.keys.sorted().map { key in
            SearchKeyRow(
                key: key,
                popularity: popularity[key] ?? 64,
                display: entries[key]?.first?.spelling ?? key,
                isListed: true)
        }
        return StubReader(entries, error: nil, keys: keys, fullText: fullText)
    }

    /// What the lookup gives.
    ///
    /// - Parameters:
    ///   - query: The query.
    ///   - fullText: What the full-text read gives.
    ///   - correcting: False after "Search instead".
    /// - Returns: The outcome.
    /// - Throws: An error of the stand-in.
    private static func outcome(
        _ query: String, fullText: [Entry] = [], correcting: Bool = true
    ) async throws -> LookupOutcome {
        let reader = try reader(fullText: fullText)
        let keyList = KeyListLoader()
        await keyList.start(reading: reader)
        return try await Lookup(reader: reader, keyList: keyList).outcome(
            for: query, correcting: correcting, turnedDown: [])
    }

    /// The first sound the lookup gives.
    ///
    /// - Parameter query: The query.
    /// - Returns: Its IPA, or nil without an entry.
    /// - Throws: An error of the stand-in.
    private static func sound(_ query: String) async throws -> String? {
        try await outcome(query).entries.first?.pronunciations.first?.ipa
    }

    @Test(arguments: [
        ("Liu Bang", "ˈljoʊ ˈbɑŋ"), ("liu bang", "ˈljoʊ ˈbɑŋ"), ("Lin Dan", "ˈlɪn ˈdɑn"),
        // Not all Chinese, or Americans: the first word is said otherwise.
        ("she ran", "ˈʃi ˈɹæn"), ("Ben Chen", "ˈbɛn ˈtʃʌn"), ("Dan Lin", "ˈdæn ˈlɪn"),
        // A word without an entry that is clearly pinyin.
        ("Liu Zhenyi", "ˈljoʊ ˌdʒʌnˈji"), ("Park Zhenyi", "ˈpɑɹk ˌdʒʌnˈji"),
    ])
    internal func `REQ-WF-7 a full name of Chinese names takes the table's sounds`(
        query: String, sound: String
    ) async throws {
        #expect(try await Self.sound(query) == sound)
    }

    @Test(arguments: [
        ("Park Chan-wook", "ˈpɑɹk ˈtʃæn ˈwʊk"), ("Osman ad-Din", "ˈɑsmən ˈæd ˈdɪn"),
        ("Osman add-in", "ˈɑsmən ˈæˌdɪn"), ("Al Gore", "ˈæl ˈɡɔɹ"),
        ("Osman al-Gore", "ˈɑsmən æl ˈɡɔɹ"), ("Kim Le", "ˈkɪm ˈleɪ"),
        ("Osman I of York", "ˈɑsmən ðə ˈfɝst ʌv ˈjɔɹk"),
        ("final fantasy vii", "ˈfaɪnəl ˈfæntəsi ˈsɛvən"),
    ])
    internal func `D-491 hyphens, numerals, and little words in a built name`(
        query: String, sound: String
    ) async throws {
        #expect(try await Self.sound(query) == sound)
    }

    @Test(arguments: [
        ("su shi", ["su shi", "sushi"]), ("sushi", ["sushi"]), ("mac book", ["MacBook"]),
        ("Osman I", ["Osman I", "Osmani"]),
    ])
    internal func `REQ-FLOW-12 the name comes before an entry divided otherwise`(
        query: String, spellings: [String]
    ) async throws {
        #expect(try await Self.outcome(query).entries.map(\.spelling) == spellings)
    }

    @Test(arguments: [("ice crean", "ice cream"), ("new yor", "New York")])
    internal func `REQ-FLOW-13 a slip in a phrase is corrected, and not when turned down`(
        query: String, phrase: String
    ) async throws {
        let corrected = try await Self.outcome(query)
        #expect(corrected.correction == SearchCorrection(shown: phrase, typed: query))
        #expect(corrected.entries.map(\.spelling) == [phrase])
        let asTyped = try await Self.outcome(query, correcting: false)
        #expect(asTyped.correction == nil)
        #expect(asTyped.entries.map(\.spelling) == [query])
    }

    @Test
    internal func `D-489 a look-alike name is offered and comes after`() async throws {
        let kerry = try await Self.outcome("John Kerry")
        #expect(kerry.correction == nil)
        #expect(kerry.entries.map(\.spelling) == ["John Kerry"])
        #expect(kerry.didYouMean == ["John Kerr"])
        let other = try TestEntries.said(
            "Forbes Kerry", .person, ["ˈfɔɹbz ˈkɛɹi"], "John Forbes Kerry")
        #expect(
            try await Self.outcome("John Kerry", fullText: [other]).entries.map(\.spelling)
                == ["John Kerry", "Forbes Kerry"])
        let own = try TestEntries.said("Kerry", .person, ["ˈkɛɹi"], "John Kerry")
        #expect(try await Self.outcome("John Kerry", fullText: [own]).entries == [own])
    }

    @Test
    internal func `D-488 an unknown pinyin word is a guess after a correction`()
        async throws
    {
        let guess = try await Self.outcome("Zhenyi")
        #expect(guess.entries.first?.pronunciations.map(\.label) == [.guess])
        #expect(guess.entries.first?.pronunciations.first?.sources == [.pinyin])
        // One letter from Zhenyu, which is another name.
        #expect(guess.correction == nil)
        #expect(guess.didYouMean == ["Zhenyu"])
        #expect(try await Self.outcome("nixin").correction?.shown == "Nixon")
        #expect(try await Self.outcome("Shaquan").entries.isEmpty)
    }
}
