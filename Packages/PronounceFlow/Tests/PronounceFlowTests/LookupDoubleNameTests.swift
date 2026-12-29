import PronounceKit
import Testing

@testable import PronounceFlow

/// Tests of a single hyphenated name that no entry is named, said from its parts when each of
/// them is a name (REQ-WF-10, D-520).
@Suite(.timeLimit(.minutes(1)))
internal struct LookupDoubleNameTests {
    /// An entry of the stand-in dictionary.
    private typealias Item = StandInDictionary.Item

    /// The entries of the stand-in dictionary, whose *newton* is also a word of another sound.
    private static let items = [
        Item(.name, "Sophie", "ˈsoʊfi"), Item(.name, "Marie", "məˈɹi"),
        Item(.name, "Anne", "æn"), Item(.name, "John", "dʒɑn"), Item(.word, "newton", "ˈnjutən"),
        Item(.name, "Newton", "ˈnutən"), Item(.word, "well", "wɛl"), Item(.word, "known", "noʊn"),
        Item(.name, "Zed", "zɛd", in: "Zed (musician)"), Item(.name, "X", "ɛks"),
    ]

    /// The stand-in dictionary, its full-text read giving some entries.
    ///
    /// - Parameter matches: What every full-text read gives.
    /// - Returns: The dictionary.
    private static func dictionary(matches: [Item] = []) -> StandInDictionary {
        StandInDictionary(items, matches: matches)
    }

    @Test(arguments: [
        ("Sophie-Marie", "ˈsoʊfi məˈɹi"), ("sophie-marie", "ˈsoʊfi məˈɹi"),
        ("SOPHIE-MARIE", "ˈsoʊfi məˈɹi"), ("Sophie-Anne-Marie", "ˈsoʊfi ˈæn məˈɹi"),
        ("newton-john", "ˈnutən ˈdʒɑn"), ("Newton-John", "ˈnutən ˈdʒɑn"),
    ])
    internal func `REQ-WF-10 D-520 a double name typed with its hyphen is said from its parts`(
        query: String, sound: String
    ) async throws {
        let outcome = try await Self.dictionary().outcome(query)
        #expect(outcome.entries.count == 1)
        #expect(outcome.entries.first?.kind == .name)
        #expect(outcome.entries.first?.pronunciations.first?.ipa == sound)
        #expect(outcome.entries.first?.spelling == query)
    }

    @Test
    internal func `REQ-WF-10 D-520 an entry named so is shown as it is, and nothing is built`()
        async throws
    {
        let named = Item(.name, "Sophie-Marie", "ˈsoʊfi ˈmɑɹi")
        let outcome = try await Self.dictionary(matches: [named]).outcome("Sophie-Marie")
        #expect(outcome.entries.map(\.spelling) == ["Sophie-Marie"])
        #expect(outcome.entries.first?.pronunciations.first?.ipa == "ˈsoʊfi ˈmɑɹi")
        // The same in small letters.
        let small = try await Self.dictionary(matches: [named]).outcome("sophie-marie")
        #expect(small.entries.map(\.spelling) == ["Sophie-Marie"])
    }

    @Test
    internal func `REQ-WF-10 D-520 the hyphen keeps the order: Newton-John is no John Newton`()
        async throws
    {
        let person = Item(.person, "John Newton", "ˈdʒɑn ˈnutən", in: "John Newton (hymn writer)")
        let dictionary = Self.dictionary(matches: [person])
        let built = try await dictionary.outcome("newton-john")
        #expect(built.entries.map(\.spelling) == ["newton-john"])
        #expect(built.entries.first?.pronunciations.first?.ipa == "ˈnutən ˈdʒɑn")
        // In the order of the entry, it is the entry.
        let named = try await dictionary.outcome("john-newton")
        #expect(named.entries.map(\.spelling) == ["John Newton"])
    }

    @Test(arguments: [
        // A part that is a word only, a part that is no entry, and a part that is a name of one
        // context.
        "well-known-x", "Sophie-Wellx", "sophie-well", "well-sophie", "Sophie-Zed", "Zed-Marie",
        "Sophie-Marie-Wellx",
    ])
    internal func `REQ-WF-10 D-520 a double name with a part that is no name is built from nothing`(
        query: String
    ) async throws {
        #expect(try await Self.dictionary().outcome(query).entries.isEmpty)
    }
}
