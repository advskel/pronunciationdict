import PronounceKit
import PronounceStore
import Testing

@testable import PronounceFlow

/// Tests of step 1 of the lookup (`07` §1, REQ-FLOW-4).
internal struct ExactLookupTests {
    /// The entries a query finds in the fixture dictionary.
    ///
    /// - Parameter query: The query.
    /// - Returns: Each entry as its spelling and kind code.
    /// - Throws: An error if the fixture cannot be read.
    private static func found(_ query: String) async throws -> [String] {
        let dictionary = try await FixtureDictionary.opened()
        return try await ExactLookup(reader: dictionary.reader).entries(for: query).map { entry in
            "\(entry.spelling) \(entry.kind.code)"
        }
    }

    @Test
    internal func `REQ-FLOW-4 a word is found by its key`() async throws {
        #expect(try await Self.found("lead") == ["lead word"])
        #expect(try await Self.found(" LEAD ") == ["lead word"])
    }

    @Test
    internal func `REQ-FLOW-4 several entries come in sort order`() async throws {
        #expect(try await Self.found("peabody") == ["Peabody name", "Peabody place"])
        #expect(try await Self.found("Peabody, MA") == ["Peabody place"])
    }

    @Test
    internal func `REQ-FLOW-4 a word the dictionary lacks finds nothing`() async throws {
        #expect(try await Self.found("blorptastic").isEmpty)
    }

    @Test
    internal func `REQ-FLOW-2 a query with an empty search key finds nothing`() async throws {
        let reader = StubReader([:], error: .database("must not be read"))
        #expect(try await ExactLookup(reader: reader).entries(for: "' . -").isEmpty)
        #expect(try await ExactLookup(reader: reader).entries(for: "").isEmpty)
    }

    @Test
    internal func `D-127 an entry spelled as typed comes first, even a specific one`() async throws
    {
        let word = try TestEntries.entry(
            "new-york", .word, [TestEntries.american("ˈnuˈjɔɹk", ["cmudict"])])
        let place = try TestEntries.entry(
            "New York",
            .place,
            [TestEntries.american("ˌnuˈjɔɹk", ["wikipedia"])],
            context: "New York, New York",
            detail: nil
        )
        // The reader gives `sort` order: the word, then the place.
        let lookup = ExactLookup(reader: StubReader(["newyork": [word, place]], error: nil))
        #expect(try await lookup.entries(for: "New York") == [place, word])
        #expect(try await lookup.entries(for: "new-york") == [word, place])
        #expect(try await lookup.entries(for: "newyork") == [word, place])
        // R1-28: spaces around the query do not stop it being spelled as typed.
        #expect(try await lookup.entries(for: " New York\u{00A0}") == [place, word])
    }

    @Test
    internal func `REQ-UI-16 a failed read is thrown`() async {
        let lookup = ExactLookup(reader: StubReader([:], error: .damaged("row")))
        await #expect(throws: DictionaryReadError.damaged("row")) {
            try await lookup.entries(for: "lead")
        }
    }
}
