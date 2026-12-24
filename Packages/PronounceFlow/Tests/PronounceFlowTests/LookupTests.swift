import PronounceKit
import PronounceStore
import Testing

@testable import PronounceFlow

/// Tests of steps 1 to 5 of the lookup (`07` §1, REQ-FLOW-3, REQ-FLOW-5, REQ-SRCH-4, `07` §3).
@Suite(.timeLimit(.minutes(1)))
internal struct LookupTests {
    /// A lookup on the fixture dictionary, with its key list loaded.
    ///
    /// - Returns: The lookup.
    /// - Throws: An issue when the fixture cannot be opened.
    private static func fixture() async throws -> Lookup {
        let opened = try await FixtureDictionary.opened()
        let keyList = KeyListLoader()
        await keyList.start(reading: opened.reader)
        return Lookup(reader: opened.reader, keyList: keyList)
    }

    /// A stand-in dictionary: *black*, *bird*, and the person *Blackbeard*.
    ///
    /// - Returns: The reader.
    /// - Throws: `EntryError` for a broken rule.
    private static func blackbirdReader() throws -> StubReader {
        let black = try TestEntries.entry(
            "black", .word, [TestEntries.american("blæk", ["cmudict"])])
        let bird = try TestEntries.entry("bird", .word, [TestEntries.american("bɝd", ["amepd"])])
        let beard = try TestEntries.entry(
            "Blackbeard",
            .person,
            [TestEntries.american("ˈblækˌbɪɹd", ["wikipedia"])],
            context: "Blackbeard",
            detail: nil
        )
        return StubReader(
            ["black": [black], "bird": [bird], "blackbeard": [beard]],
            error: nil,
            keys: [
                SearchKeyRow(key: "bird", popularity: 129, display: "bird"),
                SearchKeyRow(key: "black", popularity: 161, display: "black"),
                SearchKeyRow(key: "blackbeard", popularity: 64, display: "Blackbeard"),
            ])
    }

    /// A stand-in dictionary of two drug words, each an AI answer, *mometasone* and *furoate*,
    /// and the rare *furore*.
    ///
    /// - Returns: The reader.
    /// - Throws: `EntryError` for a broken rule.
    private static func drugReader() throws -> StubReader {
        let mometasone = try TestEntries.entry(
            "mometasone", .word, [TestEntries.american("moʊˈmɛtəˌsoʊn", ["generated"])])
        let furoate = try TestEntries.entry(
            "furoate", .word, [TestEntries.american("ˈfjʊɹoʊˌeɪt", ["generated"])])
        let furore = try TestEntries.entry(
            "furore", .word, [TestEntries.american("fjʊˈɹɔɹi", ["cmudict"])])
        return StubReader(
            ["mometasone": [mometasone], "furoate": [furoate], "furore": [furore]],
            error: nil,
            keys: [
                SearchKeyRow(key: "furoate", popularity: 70, display: "furoate"),
                SearchKeyRow(key: "furore", popularity: 20, display: "furore"),
                SearchKeyRow(key: "mometasone", popularity: 60, display: "mometasone"),
            ])
    }

    /// A lookup on the drug words, with their key list loaded.
    ///
    /// - Returns: The lookup.
    /// - Throws: `EntryError` for a broken rule.
    private static func drugLookup() async throws -> Lookup {
        let reader = try Self.drugReader()
        let keyList = KeyListLoader()
        await keyList.start(reading: reader)
        return Lookup(reader: reader, keyList: keyList)
    }

    @Test
    internal func `REQ-FLOW-3 an exact entry ends the lookup at step 1`() async throws {
        let outcome = try await Self.fixture().throughStep5(
            for: "walk", correcting: true, turnedDown: [])
        #expect(outcome.entries.map(\.spelling) == ["walk"])
        #expect(outcome.correction == nil)
    }

    @Test
    internal func `REQ-IDX-1 several words that make a context's key are found at step 1`()
        async throws
    {
        // "ed koch" folds to `edkoch`, the key of *Koch*'s context, Ed Koch.
        let outcome = try await Self.fixture().throughStep5(
            for: "ed koch", correcting: true, turnedDown: [])
        #expect(outcome.entries.map(\.context) == ["Ed Koch"])
        #expect(outcome.correction == nil)
    }

    @Test
    internal func `REQ-FLOW-5 several words match by full text`() async throws {
        // R4-13: "koch ed" is no key, but its words begin the words of Ed Koch's context.
        let opened = try await FixtureDictionary.opened()
        #expect(try await opened.reader.entries(forKey: "koched").isEmpty)
        let outcome = try await Self.fixture().throughStep5(
            for: "koch ed", correcting: true, turnedDown: [])
        #expect(outcome.entries.map(\.context) == ["Ed Koch"])
        #expect(outcome.correction == nil)
    }

    @Test
    internal func `D-249 a word that is not a key takes its best match, shown as a correction`()
        async throws
    {
        let outcome = try await Self.fixture().throughStep5(
            for: "peabdoy massachusetts", correcting: true, turnedDown: [])
        #expect(outcome.entries.map(\.context) == ["Peabody, Massachusetts"])
        #expect(
            outcome.correction
                == SearchCorrection(
                    shown: "Peabody massachusetts", typed: "peabdoy massachusetts"))
        let asTyped = try await Self.fixture().throughStep5(
            for: "peabdoy massachusetts", correcting: false, turnedDown: [])
        #expect(asTyped.correction == nil)
    }

    @Test
    internal func `REQ-WF-3 step 3 builds an inflection from its base`() async throws {
        let walking = try await Self.fixture().throughStep5(
            for: "walking", correcting: true, turnedDown: [])
        let entry = try #require(walking.entries.first)
        #expect(entry.spelling == "walking")
        #expect(entry.detail == "from walk")
        #expect(entry.pronunciations.map(\.ipa) == ["ˈwɔkɪŋ", "ˈwɑkɪŋ"])
        let peabodys = try await Self.fixture().throughStep5(
            for: "peabodys", correcting: true, turnedDown: [])
        #expect(peabodys.entries.first?.kind == .name)
        #expect(peabodys.entries.first?.pronunciations.first?.ipa == "ˈpiˌbɑdiz")
    }

    @Test
    internal func `D-244 a word base comes before a name base`() async throws {
        let outcome = try await Self.fixture().throughStep5(
            for: "Polishes", correcting: true, turnedDown: [])
        let entry = try #require(outcome.entries.first)
        #expect(entry.kind == .word)
        #expect(entry.pronunciations.first?.ipa == "ˈpɑlɪʃɪz")
    }

    @Test
    internal func `D-247 word forms come before typo correction`() async throws {
        // A typo-first order would correct *reads* to *read* (one deletion, popularity 153).
        let outcome = try await Self.fixture().throughStep5(
            for: "reads", correcting: true, turnedDown: [])
        #expect(outcome.correction == nil)
        #expect(outcome.entries.first?.detail == "from read")
        // D-455: the past tense, ɹɛd, takes no ending.
        #expect(outcome.entries.first?.pronunciations.map(\.ipa) == ["ɹidz"])
    }

    @Test
    internal func `REQ-SRCH-4 a lowest cost over 1.0 offers Did you mean`() async throws {
        let outcome = try await Self.fixture().throughStep5(
            for: "porcester", correcting: true, turnedDown: [])
        #expect(outcome.entries.isEmpty)
        #expect(outcome.didYouMean == ["Worcester"])
    }

    @Test
    internal func `REQ-WF-4 step 5 composes a compound of two words`() async throws {
        let outcome = try await Self.fixture().throughStep5(
            for: "walkroute", correcting: true, turnedDown: [])
        let entry = try #require(outcome.entries.first)
        #expect(entry.detail == "from walk + route")
        // Normalizing moves the k into the second syllable's onset (REQ-SYL-3).
        #expect(entry.pronunciations.map(\.ipa) == ["ˈwɔˌkɹut"])
    }

    @Test
    internal func `REQ-WF-5 step 5 composes a name of known words`() async throws {
        let outcome = try await Self.fixture().throughStep5(
            for: "Mary Peabody", correcting: true, turnedDown: [])
        let entry = try #require(outcome.entries.first)
        #expect(entry.kind == .name)
        #expect(entry.spelling == "Mary Peabody")
        #expect(entry.pronunciations.map(\.ipa) == ["ˈmɛɹi ˈpiˌbɑdi"])
    }

    @Test
    internal func `REQ-FLOW-3 Did you mean shows above what a later step gives`() async throws {
        let reader = try Self.blackbirdReader()
        let keyList = KeyListLoader()
        await keyList.start(reading: reader)
        let outcome = try await Lookup(reader: reader, keyList: keyList).throughStep5(
            for: "blackbird", correcting: true, turnedDown: [])
        #expect(outcome.didYouMean == ["Blackbeard"])
        #expect(outcome.entries.first?.pronunciations.first?.ipa == "ˈblækˌbɝd")
    }

    @Test
    internal func `D-249 without the key list the typo steps and compounds are skipped`()
        async throws
    {
        let reader = try Self.blackbirdReader()
        let outcome = try await Lookup(reader: reader, keyList: nil).throughStep5(
            for: "blackbird", correcting: true, turnedDown: [])
        #expect(outcome.didYouMean.isEmpty)
        // D-278: no read gives one key's popularity, so no compound is built either.
        #expect(outcome.entries.isEmpty)
    }

    @Test
    internal func `D-249 after Search instead the turned-down correction is not offered`()
        async throws
    {
        let lookup = try await Self.fixture()
        let corrected = try await lookup.throughStep5(
            for: "worcseter", correcting: true, turnedDown: [])
        #expect(corrected.correction?.shown == "Worcester")
        let asTyped = try await lookup.throughStep5(
            for: "worcseter", correcting: false, turnedDown: ["Worcester"])
        #expect(asTyped.entries.isEmpty)
        #expect(asTyped.didYouMean.isEmpty)
        let offered = try await lookup.throughStep5(
            for: "worcseter", correcting: false, turnedDown: [])
        #expect(offered.didYouMean == ["Worcester"])
    }

    @Test
    internal func `D-393 several known words make a phrase before the models`() async throws {
        let outcome = try await Self.drugLookup().outcome(
            for: "mometasone furoate", correcting: true, turnedDown: [])
        let entry = try #require(outcome.entries.first)
        #expect(entry.spelling == "mometasone furoate")
        #expect(entry.kind == .word)
        #expect(entry.detail == "from mometasone + furoate")
        #expect(entry.pronunciations.map(\.ipa) == ["moʊˈmɛtəˌsoʊn ˈfjʊɹoʊˌeɪt"])
        #expect(outcome.correction == nil)
    }

    @Test
    internal func `D-393 a misspelled word of a phrase is corrected first`() async throws {
        let lookup = try await Self.drugLookup()
        let outcome = try await lookup.outcome(
            for: "mometasone fuorate", correcting: true, turnedDown: [])
        #expect(outcome.entries.map(\.spelling) == ["mometasone furoate"])
        #expect(
            outcome.correction
                == SearchCorrection(shown: "mometasone furoate", typed: "mometasone fuorate"))
        // REQ-FLOW-6: after "Search instead" the words stay as typed, so nothing is built.
        let asTyped = try await lookup.outcome(
            for: "mometasone fuorate", correcting: false, turnedDown: [])
        #expect(asTyped.entries.isEmpty)
        // A word P-SRCH-5 would not correct alone stays, so nothing is built: *furoe* is as
        // near *furore*, too rare to correct to, as *furoate*.
        let unsure = try await lookup.outcome(
            for: "mometasone furoe", correcting: true, turnedDown: [])
        #expect(unsure.entries.isEmpty)
    }

    @Test
    internal func `D-308 a compound of one word still waits for the models`() async throws {
        let lookup = try await Self.fixture()
        let outcome = try await lookup.outcome(for: "walkroute", correcting: true, turnedDown: [])
        #expect(outcome.entries.isEmpty)
        #expect(try await lookup.composed(for: "walkroute")?.detail == "from walk + route")
        // D-393: several words were tried before the models, so step 5 builds nothing more.
        #expect(try await lookup.composed(for: "Mary Peabody") == nil)
    }
}
