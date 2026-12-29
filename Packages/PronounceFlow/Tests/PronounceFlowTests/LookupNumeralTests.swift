import Testing

/// Tests of a Roman numeral among the words of a name or phrase: the rank after a name, the number
/// after any other word, and a name typed as it is written (REQ-WF-9, P-WF-5, P-WF-6, D-511).
@Suite(.timeLimit(.minutes(1)))
internal struct LookupNumeralTests {
    /// An entry of the stand-in dictionary.
    private typealias Item = StandInDictionary.Item

    /// The dictionary: *Henry* a name, *phase* and *mark* words, *Innocent* a word only, and *Xi*
    /// and *Vi* names beside the letter and the word.
    private static let dictionary = StandInDictionary([
        Item(.name, "Henry", "ˈhɛnɹi"), Item(.word, "henry", "ˈhɛnɹi"),
        Item(.name, "Louis", "ˈluɪs"), Item(.name, "David", "ˈdeɪvɪd"),
        Item(.name, "Jessica", "ˈdʒɛsɪkə"), Item(.word, "phase", "feɪz"),
        Item(.word, "mark", "mɑɹk"), Item(.name, "Mark", "mɑɹk"),
        Item(.word, "innocent", "ˈɪnəsənt"),
        Item(.word, "xi", "zaɪ"), Item(.name, "Xi", "ʃi", by: ["pinyin"]),
        Item(.name, "Vi", "vaɪ"),
        Item(.person, "Napoleon", "nəˈpoʊliən", in: "Napoleon Bonaparte"),
    ])

    @Test(arguments: [
        ("henry viii", "ˈhɛnɹi ði ˈeɪtθ"), ("Henry VIII", "ˈhɛnɹi ði ˈeɪtθ"),
        ("henry VIII", "ˈhɛnɹi ði ˈeɪtθ"), ("louis xi", "ˈluɪs ði ɪˈlɛvənθ"),
        ("Louis XI", "ˈluɪs ði ɪˈlɛvənθ"), ("henry v", "ˈhɛnɹi ðə ˈfɪfθ"),
        ("Henry V", "ˈhɛnɹi ðə ˈfɪfθ"),
    ])
    internal func `REQ-WF-9 D-511 after a name a numeral is its rank`(
        query: String, sound: String
    ) async throws {
        #expect(try await Self.dictionary.sound(query) == sound)
    }

    @Test(arguments: [
        ("napoleon iii", "nəˈpoʊliən ðə ˈθɝd"), ("Napoleon III", "nəˈpoʊliən ðə ˈθɝd"),
    ])
    internal func `REQ-WF-9 D-511 after a person's name a numeral is its rank`(
        query: String, sound: String
    ) async throws {
        // The first entry of *napoleon* is a person: a context says whom.
        #expect(try await Self.dictionary.sound(query) == sound)
    }

    @Test(arguments: [
        ("phase ii", "ˈfeɪz ˈtu"), ("phase iii", "ˈfeɪz ˈθɹi"), ("Mark II", "ˈmɑɹk ˈtu"),
        ("mark ii", "ˈmɑɹk ˈtu"), ("Phase IV", "ˈfeɪz ˈfɔɹ"),
    ])
    internal func `REQ-WF-9 D-511 after any other word a numeral is its number`(
        query: String, sound: String
    ) async throws {
        #expect(try await Self.dictionary.sound(query) == sound)
    }

    @Test(arguments: [
        ("innocent iii", "ˈɪnəsənt ðə ˈθɝd"), ("Innocent III", "ˈɪnəsənt ðə ˈθɝd"),
        ("innocent xiii", "ˈɪnəsənt ðə ˌθɝˈtinθ"),
    ])
    internal func `REQ-WF-9 P-WF-6 D-511 after a name of popes and kings a numeral is its rank`(
        query: String, sound: String
    ) async throws {
        // *Innocent* has an entry as a word only, and P-WF-6 makes it a bearer all the same.
        #expect(try await Self.dictionary.sound(query) == sound)
    }

    @Test(arguments: [
        ("David Xi", "ˈdeɪvɪd ˈʃi"), ("Jessica Vi", "ˈdʒɛsɪkə ˈvaɪ"),
        // In capitals, or in small letters, it is the rank: "louis xi" looks the same.
        ("david xi", "ˈdeɪvɪd ði ɪˈlɛvənθ"), ("David XI", "ˈdeɪvɪd ði ɪˈlɛvənθ"),
        ("jessica vi", "ˈdʒɛsɪkə ðə ˈsɪksθ"), ("Jessica VI", "ˈdʒɛsɪkə ðə ˈsɪksθ"),
    ])
    internal func `REQ-WF-9 D-511 a numeral typed as a name is written is that name`(
        query: String, sound: String
    ) async throws {
        #expect(try await Self.dictionary.sound(query) == sound)
    }

    @Test
    internal func `REQ-WF-9 D-511 a numeral written as a name is a name only with an entry`()
        async throws
    {
        // *Ii* has no entry as a name: it is the rank, as in small letters.
        #expect(try await Self.dictionary.sound("David Ii") == "ˈdeɪvɪd ðə ˈsɛkənd")
        // After a word that is no name, *Xi* is the number whatever its entries are.
        #expect(try await Self.dictionary.sound("Phase Xi") == "ˈfeɪz ɪˈlɛvən")
    }

    @Test(arguments: [
        ("cmudict", "cmudict", "Mark Vi", "ˈmɑɹk ˈvaɪ"),
        ("cmudict", "cmudict", "mark Vi", "ˈmɑɹk ˈsɪks"),
        ("cmudict", "cmudict", "Mark VI", "ˈmɑɹk ˈsɪks"),
        ("cmudict", "cmudict", "mark vi", "ˈmɑɹk ˈsɪks"),
        // Only the AI gives one of the two: *Part Ii* and *Title Ix* are no people.
        ("generated", "cmudict", "Mark Vi", "ˈmɑɹk ˈsɪks"),
        ("cmudict", "generated", "Mark Vi", "ˈmɑɹk ˈsɪks"),
    ])
    internal func `REQ-WF-9 D-511 after an everyday word typed as a first name it is a last name`(
        first: String, last: String, query: String, sound: String
    ) async throws {
        let marks = StandInDictionary([
            Item(.word, "mark", "mɑɹk"), Item(.name, "Mark", "mɑɹk", by: [first]),
            Item(.name, "Vi", "vaɪ", by: [last]),
        ])
        #expect(try await marks.sound(query) == sound)
    }
}
