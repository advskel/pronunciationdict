import Testing

@testable import PronounceFlow

/// Tests of a number among the words of a phrase: the search key drops the sign of *+2*, which is
/// no 2 (REQ-KEY-1, D-521).
@Suite(.timeLimit(.minutes(1)))
internal struct LookupDigitTests {
    /// An entry of the stand-in dictionary.
    private typealias Item = StandInDictionary.Item

    /// The entries of the phrases: *+2* has the key *2*, and *3-D* the key *3d*.
    private static let items = [
        Item(.word, "type", "taɪp"), Item(.word, "diabetes", "ˌdaɪəˈbitiz"),
        Item(.word, "+2", "plʌs"), Item(.word, "3-D", "ˌθɹiˈdi"), Item(.word, "printer", "ˈpɹɪntɚ"),
    ]

    @Test(arguments: ["type 2 diabetes", "Type 2 Diabetes", "type 2 diabetes?"])
    internal func `REQ-KEY-1 D-521 a typed 2 never takes the entry +2`(query: String) async throws {
        #expect(try await StandInDictionary(Self.items).outcome(query).entries.isEmpty)
    }

    @Test(arguments: [
        "type 0 diabetes", "type 1 diabetes", "type 10 diabetes", "type 2024 diabetes",
    ])
    internal func `REQ-KEY-1 D-521 no number takes an entry that is another number's with a sign`(
        query: String
    ) async throws {
        let number = query.split(separator: " ")[1]
        let signed = StandInDictionary(Self.items + [Item(.word, "+\(number)", "plʌs")])
        #expect(try await signed.outcome(query).entries.isEmpty)
    }

    @Test(arguments: [true, false])
    internal func `REQ-KEY-1 D-521 a typed 2 takes the entry 2 when there is one`(
        signFirst: Bool
    ) async throws {
        // The entry with its sign stands before the plain one, or after it.
        let two = Item(.word, "2", "tu")
        let dictionary = StandInDictionary(signFirst ? Self.items + [two] : [two] + Self.items)
        #expect(try await dictionary.sound("type 2 diabetes") == "ˈtaɪp ˈtu ˌdaɪəˈbitiz")
    }

    @Test
    internal func `REQ-KEY-1 D-521 a sign typed with the number takes the entry that has it`()
        async throws
    {
        let dictionary = StandInDictionary(Self.items)
        #expect(try await dictionary.sound("type +2 diabetes") == "ˈtaɪp ˈplʌs ˌdaɪəˈbitiz")
    }

    @Test
    internal func `REQ-KEY-1 D-521 a word of digits and letters takes the entry that has its key`()
        async throws
    {
        let dictionary = StandInDictionary(Self.items)
        #expect(try await dictionary.sound("3d printer") == "ˌθɹiˈdi ˈpɹɪntɚ")
        #expect(try await dictionary.sound("3D Printer") == "ˌθɹiˈdi ˈpɹɪntɚ")
    }
}
