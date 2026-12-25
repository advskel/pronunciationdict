import PronounceKit
import PronounceStore
import Testing

@testable import PronounceFlow

/// Tests of the corrections of steps 2 and 4 (`07` §1, REQ-FLOW-5, REQ-FLOW-6, REQ-SRCH-4,
/// D-249, D-285).
@Suite(.timeLimit(.minutes(1)))
internal struct LookupCorrectionTests {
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

    /// A lookup on a stand-in dictionary with some keys, whose full-text read looks through
    /// Peabody, Massachusetts and a person, Maslach of Peabody.
    ///
    /// - Parameter keys: The keys, in key order.
    /// - Returns: The lookup, with its key list loaded.
    /// - Throws: `EntryError` for a broken rule.
    private static func lookup(keys: [SearchKeyRow]) async throws -> Lookup {
        let peabody = try TestEntries.entry(
            "Peabody",
            .place,
            [TestEntries.american("ˈpibədi", ["wikipedia"])],
            context: "Peabody, Massachusetts",
            detail: nil
        )
        let maslach = try TestEntries.entry(
            "Maslach",
            .person,
            [TestEntries.american("ˈmæzlɑk", ["wikipedia"])],
            context: "Maslach of Peabody",
            detail: nil
        )
        let reader = WordPrefixReader(
            keys: keys,
            entries: [peabody, maslach]
        )
        let keyList = KeyListLoader()
        await keyList.start(reading: reader)
        return Lookup(reader: reader, keyList: keyList)
    }

    /// A key of the stand-in dictionary.
    ///
    /// - Parameters:
    ///   - key: The key.
    ///   - popularity: Its popularity.
    ///   - display: Its display text.
    /// - Returns: The row.
    private static func row(_ key: String, _ popularity: Int, _ display: String) -> SearchKeyRow {
        SearchKeyRow(key: key, popularity: popularity, display: display)
    }

    /// A lookup on a stand-in dictionary with *address* and the AI surname *Adres* (R4-42).
    ///
    /// - Parameter withAddress: Whether *address* is there.
    /// - Returns: The lookup, with its key list loaded.
    /// - Throws: `EntryError` for a broken rule.
    private static func adressLookup(withAddress: Bool) async throws -> Lookup {
        let address = try TestEntries.entry(
            "address", .word, [TestEntries.american("ˈædɹɛs", ["cmudict"])])
        let adres = try TestEntries.entry(
            "Adres", .name, [TestEntries.american("ˈɑdɹɛs", ["generated"])])
        let rows =
            (withAddress ? [Self.row("address", 150, "address")] : [])
            + [Self.row("adres", 60, "Adres")]
        let reader = StubReader(
            withAddress ? ["address": [address], "adres": [adres]] : ["adres": [adres]],
            error: nil,
            keys: rows
        )
        let keyList = KeyListLoader()
        await keyList.start(reading: reader)
        return Lookup(reader: reader, keyList: keyList)
    }

    @Test(arguments: [
        ("peabdoy, massachusetts", "Peabody, massachusetts"),
        ("peabdoy/massachusetts", "Peabody/massachusetts"),
        ("peabdoy-massachusetts", "Peabody-massachusetts"),
        ("peabdoy ,  massachusetts.", "Peabody ,  massachusetts."),
    ])
    internal func `REQ-FLOW-5 a correction replaces only the corrected words of the query`(
        _ typed: String, _ shown: String
    ) async throws {
        // R3-13: the commas, hyphens, slashes, and spaces between the words stay.
        let outcome = try await Self.fixture().outcome(
            for: typed, correcting: true, turnedDown: [])
        #expect(outcome.entries.map(\.context) == ["Peabody, Massachusetts"])
        #expect(outcome.correction == SearchCorrection(shown: shown, typed: typed))
    }

    @Test
    internal func `D-285 a word that some key starts with is left as typed`() async throws {
        // *massach* may only be unfinished: without this rule its best whole-key match,
        // *Maslach*, replaced it.
        let lookup = try await Self.lookup(keys: [
            Self.row("maslach", 70, "Maslach"), Self.row("massachusetts", 100, "Massachusetts"),
            Self.row("peabody", 89, "Peabody"),
        ])
        let outcome = try await lookup.outcome(
            for: "peabdoy massach", correcting: true, turnedDown: [])
        #expect(outcome.entries.map(\.context) == ["Peabody, Massachusetts"])
        #expect(outcome.correction?.shown == "Peabody massach")
        #expect(outcome.correction?.typed == "peabdoy massach")
        // A word no key starts with still takes its best match.
        let replaced = try await lookup.outcome(
            for: "peabdoy maslahc", correcting: true, turnedDown: [])
        #expect(replaced.correction?.shown == "Peabody Maslach")
        #expect(replaced.entries.map(\.context) == ["Maslach of Peabody"])
    }

    @Test
    internal func `D-285 after Search instead, step 4 leaves out every text it is given`()
        async throws
    {
        let lookup = try await Self.fixture()
        let offered = try await lookup.outcome(
            for: "peabdoy, massachusetts", correcting: false, turnedDown: ["Peabody, massachusetts"]
        )
        #expect(offered.didYouMean == ["Peabody, Massachusetts"])
        let leftOut = try await lookup.outcome(
            for: "peabdoy, massachusetts",
            correcting: false,
            turnedDown: ["Peabody, massachusetts", "Peabody", "Peabody, Massachusetts"]
        )
        #expect(leftOut.didYouMean.isEmpty)
        #expect(leftOut.entries.isEmpty)
    }

    @Test
    internal func `P-SRCH-6 at most three Did you mean words show, the best first`() async throws {
        // R3-34: five keys are one changed letter from *blorf*, none popular enough to correct
        // to (P-SRCH-5).
        let lookup = try await Self.lookup(keys: [
            Self.row("blarf", 10, "blarf"), Self.row("blerf", 30, "blerf"),
            Self.row("blirf", 50, "blirf"),
            Self.row("blorg", 20, "blorg"), Self.row("blurf", 40, "blurf"),
        ])
        let outcome = try await lookup.outcome(for: "blorf", correcting: true, turnedDown: [])
        #expect(outcome.correction == nil)
        // D-354: P-SRCH-6 is PronounceKit's, which step 4 reads there.
        #expect(outcome.didYouMean.count == 3)
        // P-SRCH-4: a neighboring key costs less than another letter, then the popular first.
        #expect(outcome.didYouMean == ["blirf", "blorg", "blurf"])
    }

    @Test
    internal func `D-353 step 3 builds nothing from an AI-only base when step 4 corrects`()
        async throws
    {
        // *address* and *Adres* tie at 0.5 for *adress*; *address* is 90 more popular, so
        // step 4 corrects to it, and step 3 does not build "adress, from Adres".
        let lookup = try await Self.adressLookup(withAddress: true)
        let outcome = try await lookup.outcome(for: "adress", correcting: true, turnedDown: [])
        #expect(outcome.entries.map(\.spelling) == ["address"])
        #expect(outcome.correction == SearchCorrection(shown: "address", typed: "adress"))
        // After "Search instead" step 4 corrects nothing, so step 3 builds from the AI answer.
        let asTyped = try await lookup.outcome(
            for: "adress", correcting: false, turnedDown: ["address"])
        #expect(asTyped.entries.first?.detail == "from Adres")
        // With nothing to correct to (*Adres* is under P-SRCH-5's 64), step 3 builds from it.
        let alone = try await Self.adressLookup(withAddress: false)
        let built = try await alone.outcome(for: "adress", correcting: true, turnedDown: [])
        #expect(built.entries.first?.detail == "from Adres")
        #expect(built.correction == nil)
    }

    @Test
    internal func `D-413 a form of an AI-only name is not corrected to the name itself`()
        async throws
    {
        let entries = try [
            "tionne": [
                TestEntries.entry(
                    "Tionne", .name, [TestEntries.american("tiˈɑn", ["generated"])])
            ],
            "tonnes": [
                TestEntries.entry("tonnes", .word, [TestEntries.american("tʌnz", ["cmudict"])])
            ],
        ]
        // *Tionne* is the nearest key to *Tionnes*, popular enough to be corrected to.
        let near = StubReader(entries, error: nil, keys: [Self.row("tionne", 110, "Tionne")])
        // With only *tonnes* to correct to, a plural is taken for a typo of it (D-353), and a
        // possessive, whose apostrophe nobody types by mistake, is not.
        let far = StubReader(entries, error: nil, keys: [Self.row("tonnes", 110, "tonnes")])
        for (reader, query, corrected) in [
            (near, "tionnes", nil), (near, "Tionne's", nil), (far, "Tionne's", nil),
            (far, "tionnes", "tonnes"),
        ] {
            let keyList = KeyListLoader()
            await keyList.start(reading: reader)
            let outcome = try await Lookup(reader: reader, keyList: keyList)
                .outcome(for: query, correcting: true, turnedDown: [])
            #expect(outcome.correction?.shown == corrected, "\(query)")
            #expect(
                outcome.entries.first?.detail == (corrected == nil ? "from Tionne" : nil),
                "\(query)")
        }
    }

    @Test
    internal func `D-404 a word only an unlisted key has is known, so it is not corrected`()
        async throws
    {
        // *Peabodi* is an AI-only surname one letter from *Peabody*: the list lacks it, but the
        // dictionary has it, so the query keeps it.
        let rows = [
            SearchKeyRow(key: "maslach", popularity: 70, display: "Maslach"),
            SearchKeyRow(key: "peabodi", popularity: 40, display: "Peabodi", isListed: false),
            SearchKeyRow(key: "peabody", popularity: 89, display: "Peabody"),
        ]
        let known = try await Self.lookup(keys: rows).outcome(
            for: "peabodi maslach", correcting: true, turnedDown: [])
        #expect(known.correction == nil)
        let unknown = try await Self.lookup(keys: rows.filter(\.isListed)).outcome(
            for: "peabodi maslach", correcting: true, turnedDown: [])
        #expect(unknown.correction?.shown == "Peabody maslach")
    }
}
