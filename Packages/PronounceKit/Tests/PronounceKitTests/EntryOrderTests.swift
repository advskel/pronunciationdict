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
}
