import PronounceKit
import PronounceStore
import Testing

@testable import PronounceFlow

/// Tests of which entry the lookup takes for a base or a part, and of what it does without the
/// key list (`07` §1, §3, REQ-FLOW-4, REQ-WF-1, REQ-WF-4, REQ-WF-5, D-277, D-278).
@Suite(.timeLimit(.minutes(1)))
internal struct LookupPartsTests {
    /// The stand-in dictionary's keys, in key order, with their popularity.
    private static let keys = [
        ("bill", 150, "Bill"), ("delulu", 1, "delulu"), ("hud", 80, "HUD"),
        ("motherinlaw", 90, "mother-in-law"),
        ("pad", 110, "PAD"),
        ("pads", 120, "pads"), ("stand", 140, "stand"), ("start", 160, "START"),
    ]

    /// A `word` entry with one American pronunciation.
    ///
    /// - Parameters:
    ///   - spelling: The spelling.
    ///   - ipa: The pronunciation.
    /// - Returns: The entry.
    /// - Throws: `EntryError` for a broken rule.
    private static func word(_ spelling: String, _ ipa: String) throws -> Entry {
        try TestEntries.entry(spelling, .word, [TestEntries.american(ipa, ["cmudict"])])
    }

    /// A stand-in dictionary where the plain words sort before capitals-only entries, as `sort`
    /// order has them (REQ-IDX-3): start and START, pad and PAD, maybe hud and HUD, the word and
    /// the name Bill, and *pads*, a key under *pad* that is more popular than it (R3-2).
    ///
    /// - Parameter plainHud: Whether the small-letter word *hud* is there.
    /// - Returns: The reader.
    /// - Throws: `EntryError` for a broken rule.
    private static func reader(plainHud: Bool = true) throws -> StubReader {
        let bill = try TestEntries.entry("Bill", .name, [TestEntries.american("bɪl", ["cmudict"])])
        let huds = (plainHud ? [try word("hud", "hʌd")] : []) + [try word("HUD", "hʊd")]
        return StubReader(
            [
                "bill": [bill, try word("bill", "bɪl")],
                "delulu": [try word("delulu", "dɪˈlulu")],
                "hud": huds,
                "motherinlaw": [try word("mother-in-law", "ˈmʌðəɹɪnˌlɔ")],
                "pad": [try word("pad", "pæd"), try word("PAD", "ˌpiˌeɪˈdi")],
                "pads": [try word("pads", "pædz")],
                "stand": [try word("stand", "stænd")],
                "start": [try word("start", "stɑɹt"), try word("START", "stɑt")],
            ],
            error: nil,
            keys: keys.map { SearchKeyRow(key: $0.0, popularity: $0.1, display: $0.2) }
        )
    }

    /// A lookup on a reader, with its key list loaded.
    ///
    /// - Parameter reader: The reader.
    /// - Returns: The lookup.
    private static func lookup(on reader: any EntryReading) async -> Lookup {
        let keyList = KeyListLoader()
        await keyList.start(reading: reader)
        _ = await keyList.finished()
        return Lookup(reader: reader, keyList: keyList)
    }

    /// What a lookup on the stand-in dictionary gives a query.
    ///
    /// - Parameter query: The query.
    /// - Returns: The first entry's detail and first pronunciation; nothing when there is no
    ///   entry.
    /// - Throws: An error for a broken rule or a failed read.
    private static func built(_ query: String) async throws -> [String] {
        let outcome = try await lookup(on: reader()).throughStep5(
            for: query, correcting: true, turnedDown: [])
        guard let entry = outcome.entries.first else {
            return []
        }
        return [entry.detail ?? "", entry.pronunciations.first?.ipa ?? ""]
    }

    @Test
    internal func `D-277 step 1 shows the entry spelled exactly as typed first`() async throws {
        let lookup = await Self.lookup(on: try Self.reader())
        for (query, order) in [
            ("start", ["start", "START"]), ("START", ["START", "start"]),
            // Neither is spelled so: both are, ignoring case, and keep `sort` order.
            ("Start", ["start", "START"]),
        ] {
            let outcome = try await lookup.throughStep5(
                for: query, correcting: true, turnedDown: [])
            // REQ-FLOW-4: the entries stay in `sort` order; the text places their cards.
            #expect(outcome.entries.map(\.spelling) == ["start", "START"])
            let cards = CardBuilder(sources: []).cards(for: outcome.entries, typed: outcome.text)
            #expect(cards.map(\.spelling) == order)
        }
    }

    @Test
    internal func `D-277 an inflection's base is the entry spelled as typed`() async throws {
        #expect(try await Self.built("hudding") == ["from hud", "ˈhʌdɪŋ"])
        #expect(try await Self.built("HUDDING") == ["from HUD", "ˈhʊdɪŋ"])
        // Without the plain word, the capitals-only entry is the base.
        let capitalsOnly = await Self.lookup(on: try Self.reader(plainHud: false))
        let outcome = try await capitalsOnly.throughStep5(
            for: "hudding", correcting: true, turnedDown: [])
        #expect(outcome.entries.first?.detail == "from HUD")
    }

    @Test
    internal func `D-277 a compound's parts are the entries spelled as the query has them`()
        async throws
    {
        #expect(try await Self.built("padstand") == ["from pad + stand", "ˈpædˌstænd"])
        #expect(try await Self.built("PADstand") == ["from PAD + stand", "ˌpiˌeɪˈdiˌstænd"])
        #expect(try await Self.built("startpad") == ["from start + pad", "ˈstɑɹtˌpæd"])
        // R3-14: punctuation the search key ignores is no part of how a part is typed.
        #expect(try await Self.built("start.pad") == ["from start + pad", "ˈstɑɹtˌpæd"])
    }

    @Test
    internal func `REQ-WF-4 no abbreviation is part of a compound in small letters`() async throws {
        let lookup = await Self.lookup(on: try Self.reader(plainHud: false))
        let outcome = try await lookup.throughStep5(
            for: "hudstand", correcting: true, turnedDown: [])
        #expect(outcome.entries.isEmpty)
    }

    @Test
    internal func `REQ-FLOW-9 a typed possessive is no other word that its key also spells`()
        async throws
    {
        let brand = try TestEntries.entry(
            "Pads", .brand, [TestEntries.american("ˈpædoʊs", ["generated"])])
        let base = try Self.word("pad", "pæd")
        let plural = try Self.word("pads", "pædz")
        let store = try Self.word("Pad's", "pædz")
        for (entries, query, spelling) in [
            ([brand], "pad's", "pad's"), ([brand], "pads", "Pads"),
            // An entry with the possessive's sound, or with an apostrophe, answers it.
            ([brand, plural], "pad's", "Pads"), ([store], "pad's", "Pad's"),
            // R6-32: a sign the search key ignores does not hide the ending.
            ([brand], "pad's?", "pad's"),
        ] {
            let lookup = await Self.lookup(
                on: StubReader(["pads": entries, "pad": [base]], error: nil))
            let outcome = try await lookup.outcome(for: query, correcting: true, turnedDown: [])
            #expect(outcome.entries.first?.spelling == spelling, "\(query)")
        }
        // REQ-WF-1: a base only the AI answers give does not outweigh an entry.
        let weak = try TestEntries.entry(
            "Pad", .name, [TestEntries.american("pɑd", ["generated"])])
        let lookup = await Self.lookup(
            on: StubReader(["pads": [brand], "pad": [weak]], error: nil))
        let outcome = try await lookup.outcome(for: "pad's", correcting: true, turnedDown: [])
        #expect(outcome.entries == [brand])
    }

    @Test
    internal func `REQ-WF-3 a possessive also comes from the pronoun of a split word`() async throws
    {
        let one = try [([PronunciationTag.numeral], "wɑn"), ([.pronoun], "wʌn")].map { sense, ipa in
            try Entry(
                spelling: "one",
                kind: .word,
                pronunciations: [TestEntries.american(ipa, ["cmudict"])],
                sense: sense
            )
        }
        let lookup = await Self.lookup(on: StubReader(["one": one], error: nil))
        let outcome = try await lookup.outcome(for: "one's", correcting: true, turnedDown: [])
        #expect(outcome.entries.first?.pronunciations.map(\.ipa) == ["wʌnz"])
    }

    @Test
    internal func `D-277 a name's part is the entry spelled as typed`() async throws {
        #expect(try await Self.built("start delulu") == ["from start + delulu", "ˈstɑɹt dɪˈlulu"])
        #expect(try await Self.built("START delulu") == ["from START + delulu", "ˈstɑt dɪˈlulu"])
        #expect(try await Self.built("Start delulu") == ["from start + delulu", "ˈstɑɹt dɪˈlulu"])
    }

    @Test
    internal func `D-278 when the key list failed to load, no compound is built`() async throws {
        let failing = KeyListProbeReader(try Self.reader(), failsKeyList: true, gate: nil)
        let keyList = KeyListLoader()
        await keyList.start(reading: failing)
        #expect(await keyList.finished() == nil)
        #expect(failing.loads == 1)
        // R3-2: *pad* is not the most popular key that starts with "pad", and no read gives
        // one key's popularity, so in this state compounds are skipped, as step 4 is.
        for lookup in [
            Lookup(reader: failing, keyList: keyList), Lookup(reader: failing, keyList: nil),
        ] {
            let compound = try await lookup.throughStep5(
                for: "padstand", correcting: true, turnedDown: [])
            #expect(compound.entries.isEmpty)
            #expect(compound.didYouMean.isEmpty)
            // D-249: step 4 needs the list too: no correction and no "Did you mean".
            let typo = try await lookup.throughStep5(for: "strat", correcting: true, turnedDown: [])
            #expect(typo.entries.isEmpty)
            #expect(typo.correction == nil)
            #expect(typo.didYouMean.isEmpty)
            // Step 3 and a name of several words need no key list.
            let inflected = try await lookup.throughStep5(
                for: "hudding", correcting: true, turnedDown: [])
            #expect(inflected.entries.first?.detail == "from hud")
            let name = try await lookup.throughStep5(
                for: "start delulu", correcting: true, turnedDown: [])
            #expect(name.entries.first?.detail == "from start + delulu")
        }
        // With the list, the same reader's compound is built, and the typo corrected.
        #expect(try await Self.built("padstand").first == "from pad + stand")
        let corrected = try await Self.lookup(on: try Self.reader()).throughStep5(
            for: "strat", correcting: true, turnedDown: [])
        #expect(corrected.correction?.shown == "START")
    }

    @Test
    internal func `REQ-WF-5 a part known only by inflection joins a name`() async throws {
        let outcome = try await Self.lookup(on: try Self.reader()).throughStep5(
            for: "Bill delulus", correcting: true, turnedDown: [])
        let entry = try #require(outcome.entries.first)
        #expect(entry.kind == .name)
        #expect(entry.pronunciations.map(\.ipa) == ["ˈbɪl dɪˈluluz"])
        // A word no rule gives stops the name.
        let unknown = try await Self.lookup(on: try Self.reader()).throughStep5(
            for: "Bill zzyzx", correcting: true, turnedDown: [])
        #expect(unknown.entries.isEmpty)
    }

    @Test
    internal func `D-301 words joined only by hyphens are one word in steps 3 and 5`() async throws
    {
        // Step 3 inflects the whole, not three words each stressed (O-158).
        #expect(try await Self.built("mother-in-law's") == ["from mother-in-law", "ˈmʌðəɹɪnˌlɔz"])
        // Step 5 builds a compound of the parts, not a name of two words.
        #expect(try await Self.built("pad-stand") == ["from pad + stand", "ˈpædˌstænd"])
        #expect(try await Self.built("pad stand") == ["from pad + stand", "ˈpæd ˈstænd"])
    }

    @Test
    internal func `D-301 a hyphen-joined word of a name is looked up whole`() async throws {
        // R4-11: *mother-in-law* is one part of the name, found exactly or by inflection, not
        // three words each looked up and stressed.
        #expect(
            try await Self.built("Bill mother-in-law") == [
                "from Bill + mother-in-law", "ˈbɪl ˈmʌðəɹɪnˌlɔ",
            ])
        #expect(
            try await Self.built("Bill, mother-in-law's") == [
                "from Bill + mother-in-law's", "ˈbɪl ˈmʌðəɹɪnˌlɔz",
            ])
    }

    @Test
    internal func `REQ-KEY-1 punctuation the search key ignores does not stop steps 3 to 5`()
        async throws
    {
        // R3-12, R3-14: the same built forms as without the period or the question mark.
        #expect(try await Self.built("hudding.") == ["from hud", "ˈhʌdɪŋ"])
        #expect(try await Self.built("padstand?") == ["from pad + stand", "ˈpædˌstænd"])
        #expect(try await Self.built("pad.stand") == ["from pad + stand", "ˈpædˌstænd"])
        #expect(try await Self.built("start delulu.") == ["from start + delulu", "ˈstɑɹt dɪˈlulu"])
        let fixture = try await FixtureDictionary.opened()
        let outcome = try await Self.lookup(on: fixture.reader).throughStep5(
            for: "delulus.", correcting: true, turnedDown: [])
        #expect(outcome.correction == nil)
        #expect(outcome.entries.first?.detail == "from delulu")
    }
}
