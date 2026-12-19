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
        #expect(outcome.didYouMean.count == FlowConstants.didYouMeanCount)
        #expect(FlowConstants.didYouMeanCount == 3)
        // P-SRCH-4: a neighboring key costs less than another letter, then the popular first.
        #expect(outcome.didYouMean == ["blirf", "blorg", "blurf"])
    }
}
