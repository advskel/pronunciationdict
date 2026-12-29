import Testing

@testable import PronounceFlow

/// Tests of initials typed with periods and no spaces, *C.S. Lewis* (REQ-WF-5, D-521).
@Suite(.timeLimit(.minutes(1)))
internal struct LookupInitialsTests {
    /// An entry of the stand-in dictionary.
    private typealias Item = StandInDictionary.Item

    /// The letters, the names, and *B.B.*, which is written with its periods.
    private static let items = [
        Item(.word, "c", "si"), Item(.word, "s", "ɛs"), Item(.word, "b", "bi"),
        Item(.word, "j", "dʒeɪ"), Item(.word, "r", "ɑɹ"), Item(.name, "Lewis", "ˈluɪs"),
        Item(.name, "King", "kɪŋ"), Item(.name, "Tolkien", "ˈtɑlkin"),
        Item(.name, "B.B.", "ˈbibi"),
    ]

    @Test(arguments: [
        ("c.s. lewis", "ˈsi ˈɛs ˈluɪs"), ("C.S. Lewis", "ˈsi ˈɛs ˈluɪs"),
        ("c.s lewis", "ˈsi ˈɛs ˈluɪs"), ("c. s. lewis", "ˈsi ˈɛs ˈluɪs"),
        ("j.r.r. tolkien", "ˈdʒeɪ ˈɑɹ ˈɑɹ ˈtɑlkin"), ("J.R.R. Tolkien", "ˈdʒeɪ ˈɑɹ ˈɑɹ ˈtɑlkin"),
    ])
    internal func `REQ-WF-5 D-521 initials typed without spaces are said letter by letter`(
        query: String, sound: String
    ) async throws {
        #expect(try await StandInDictionary(Self.items).sound(query) == sound)
    }

    @Test(arguments: [("b.b. king", "ˈbibi ˈkɪŋ"), ("B.B. King", "ˈbibi ˈkɪŋ")])
    internal func `REQ-WF-5 D-521 initials that an entry writes with its periods are said as it`(
        query: String, sound: String
    ) async throws {
        #expect(try await StandInDictionary(Self.items).sound(query) == sound)
    }

    @Test
    internal func `REQ-WF-5 D-521 initials no entry writes with periods are said letter by letter`()
        async throws
    {
        // Without *B.B.*, the same letters are said one by one.
        let without = Array(Self.items.dropLast())
        #expect(try await StandInDictionary(without).sound("b.b. king") == "ˈbi ˈbi ˈkɪŋ")
        // An entry that has their key, but is not written with periods, is no reason to keep them.
        // CMUdict's *c.s*, the plural of the letter, lacks the last one.
        let plain =
            without + [
                Item(.word, "C's", "siz"), Item(.word, "CS", "ˌsiˈɛs"), Item(.word, "c.s", "siz"),
            ]
        for query in ["c.s. lewis", "c.s lewis"] {
            #expect(try await StandInDictionary(plain).sound(query) == "ˈsi ˈɛs ˈluɪs")
        }
    }

    @Test(arguments: ["x.y. lewis", "c.x. lewis", "c.s. nobody"])
    internal func `REQ-WF-5 D-521 initials with a letter that has no entry make no name`(
        query: String
    ) async throws {
        #expect(try await StandInDictionary(Self.items).outcome(query).entries.isEmpty)
    }
}
