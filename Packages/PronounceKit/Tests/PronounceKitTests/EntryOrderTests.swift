import PronounceKit
import Testing

/// Tests of the order the lookup shows entries in (REQ-FLOW-4, D-277, D-429, D-447).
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
}
