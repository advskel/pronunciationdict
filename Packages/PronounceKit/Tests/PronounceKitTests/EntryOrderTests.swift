import PronounceKit
import Testing

/// Tests of the order the lookup shows entries in (REQ-FLOW-4, D-277, D-429, D-447, D-460).
internal struct EntryOrderTests {
    /// Entries of some spellings, each a word or a name.
    ///
    /// - Parameter spelled: The spellings with their kinds.
    /// - Returns: The entries.
    /// - Throws: `EntryError`.
    private static func entries(_ spelled: [(String, EntryKind)]) throws -> [Entry] {
        try spelled.map { spelling, kind in
            try Entry(
                spelling: spelling,
                kind: kind,
                pronunciations: [
                    try Pronunciation(
                        ipa: "stɑɹt",
                        language: .americanEnglish,
                        label: .common,
                        sources: [SourceCode(rawValue: "cmudict")],
                        confidence: 1
                    )
                ]
            )
        }
    }

    /// An entry whose one sound comes from some sources.
    ///
    /// - Parameters:
    ///   - spelling: The spelling.
    ///   - kind: The kind.
    ///   - sources: The codes of the sources that give the sound.
    /// - Returns: The entry.
    /// - Throws: `EntryError`.
    private static func entry(_ spelling: String, _ kind: EntryKind, _ sources: [String]) throws
        -> Entry
    {
        try Entry(
            spelling: spelling,
            kind: kind,
            pronunciations: [
                try Pronunciation(
                    ipa: "dɑnt",
                    language: .americanEnglish,
                    label: .common,
                    sources: sources.map(SourceCode.init(rawValue:)),
                    confidence: 1
                )
            ]
        )
    }

    @Test
    internal func `REQ-FLOW-4 a query in small letters keeps the order given`() throws {
        let entries = try Self.entries([
            ("sta-rt", .word), ("START", .place), ("start", .word), ("Start", .place),
        ])
        #expect(EntryOrder.places(of: entries, typed: " start ") == [1, 2, 3, 0])
    }

    @Test
    internal func `D-277 a query with a capital shows what is spelled exactly so first`() throws {
        let entries = try Self.entries([("start", .word), ("START", .name), ("Start", .place)])
        #expect(EntryOrder.places(of: entries, typed: "Start") == [2, 0, 1])
        #expect(EntryOrder.places(of: entries, typed: "START") == [1, 0, 2])
    }

    @Test
    internal func `D-460 a query without an accent says nothing of accents`() throws {
        let entries = try Self.entries([("Gdańsk", .place), ("Gdansk", .name), ("gdansk", .word)])
        #expect(EntryOrder.places(of: entries, typed: "gdansk") == [0, 1, 2])
        // Capitals still count in a query that has one.
        #expect(EntryOrder.places(of: entries, typed: "Gdansk") == [0, 1, 2])
        #expect(EntryOrder.places(of: entries, typed: "GDANSK") == [0, 1, 2])
        // A letter that no accent makes, and the ʻokina.
        let others = try Self.entries([
            ("lodz", .word), ("Łódź", .place), ("Hawaiʻi", .place), ("Hawaii", .place),
        ])
        #expect(EntryOrder.places(of: others, typed: "Lodz") == [1, 0, 2, 3])
        #expect(EntryOrder.places(of: others, typed: "hawaii") == [2, 3, 0, 1])
    }

    @Test
    internal func `D-460 a query with an accent puts the spelling that has it first`() throws {
        let entries = try Self.entries([
            ("resume", .word), ("resumé", .word), ("résumé", .word), ("Résumé", .title),
        ])
        #expect(EntryOrder.places(of: entries, typed: "résumé") == [2, 3, 0, 1])
        #expect(EntryOrder.places(of: entries, typed: "Résumé") == [3, 2, 0, 1])
    }

    @Test(arguments: [EntryKind.word, .place, .brand])
    internal func `REQ-FLOW-4 D-521 a rare name gives way in small letters to a non-name`(
        first: EntryKind
    ) throws {
        // The apostrophe parts *don't* from "dont", so only *Dont* is spelled so.
        let entries = [
            try Self.entry("don't", first, ["cmudict"]),
            try Self.entry("Dont", .name, ["generated"]),
        ]
        #expect(EntryOrder.places(of: entries, typed: "dont") == [0, 1])
        #expect(EntryOrder.places(of: entries, typed: "  dont ") == [0, 1])
        // Nothing is left out: the name follows.
        #expect(Set(EntryOrder.places(of: entries, typed: "dont")) == [0, 1])
    }

    @Test(arguments: [
        ["cmudict"], ["generated", "cmudict"], ["generated", "pinyin"], ["pinyin"],
    ])
    internal func `REQ-FLOW-4 D-521 a name that a source gives comes first in small letters`(
        sources: [String]
    ) throws {
        let entries = [
            try Self.entry("don't", .word, ["cmudict"]), try Self.entry("Dont", .name, sources),
        ]
        #expect(EntryOrder.places(of: entries, typed: "dont") == [1, 0])
    }

    @Test(arguments: ["Dont", "DONT", "dOnt", " Dont "])
    internal func `REQ-FLOW-4 D-521 a rare name comes first for a query with a capital`(
        typed: String
    ) throws {
        let entries = [
            try Self.entry("don't", .word, ["cmudict"]),
            try Self.entry("Dont", .name, ["generated"]),
        ]
        #expect(EntryOrder.places(of: entries, typed: typed) == [1, 0])
    }

    @Test
    internal func `REQ-FLOW-4 D-521 a rare name comes first when the first entry is a name`()
        throws
    {
        let names = [
            try Self.entry("Don't", .name, ["cmudict"]),
            try Self.entry("don't", .word, ["cmudict"]),
            try Self.entry("Dont", .name, ["generated"]),
        ]
        #expect(EntryOrder.places(of: names, typed: "dont") == [2, 0, 1])
        // The same entries with a word first: the rare name stays where it was given.
        let word = [
            try Self.entry("don't", .word, ["cmudict"]),
            try Self.entry("Don't", .name, ["cmudict"]),
            try Self.entry("Dont", .name, ["generated"]),
        ]
        #expect(EntryOrder.places(of: word, typed: "dont") == [0, 1, 2])
    }

    @Test
    internal func `REQ-FLOW-4 D-521 only a rare name gives way, not a word the AI gave`() throws {
        let entries = [
            try Self.entry("don't", .word, ["cmudict"]),
            try Self.entry("Dont", .name, ["generated"]),
            try Self.entry("dont", .word, ["generated"]),
            try Self.entry("DONT", .name, ["generated"]),
        ]
        #expect(EntryOrder.places(of: entries, typed: "dont") == [2, 0, 1, 3])
    }

    @Test
    internal func `D-460 the most of the typed words come first`() throws {
        let entries = try Self.entries([
            ("Voight", .person), ("Jolie-Pitt", .person), ("Angelina Jolie Voight", .person),
            ("Angelina Jolie", .person), ("Jolie", .person),
        ])
        // As typed; both words and one more; one word; one word and one more; none.
        #expect(EntryOrder.places(of: entries, typed: "angelina jolie") == [3, 2, 4, 1, 0])
        // A query of one word leaves the rest as they are, and so does a word typed twice.
        #expect(EntryOrder.places(of: entries, typed: "jolie") == [4, 0, 1, 2, 3])
        #expect(EntryOrder.places(of: entries, typed: "Pago Pago") == [0, 1, 2, 3, 4])
    }

    @Test
    internal func `REQ-REV-12 D-521 the review's cards put a rare name first, as they did`() throws
    {
        let entries = [
            try Self.entry("don't", .word, ["cmudict"]),
            try Self.entry("Dont", .name, ["generated"]),
        ]
        #expect(EntryOrder.places(of: entries, typed: "dont", rareNamesLead: true) == [1, 0])
        #expect(EntryOrder.places(of: entries, typed: "dont", rareNamesLead: false) == [0, 1])
    }

    @Test
    internal func `REQ-FLOW-4 D-521 of two alike the one that only spaces part comes first`() throws
    {
        let entries = try Self.entries([
            ("X'box", .place), ("Xbox", .brand), ("Box", .name), ("X Box Live", .brand),
        ])
        #expect(EntryOrder.places(of: entries, typed: "x box") == [3, 2, 1, 0])
        #expect(EntryOrder.places(of: entries, typed: "X  Box") == [3, 2, 1, 0])
        #expect(EntryOrder.places(of: entries, typed: "xbox") == [1, 0, 2, 3])
        // An accent that the text lacks parts nothing.
        let cafe = try Self.entries([("Ca'fe", .place), ("café", .word)])
        #expect(EntryOrder.places(of: cafe, typed: "ca fe") == [1, 0])
    }
}
