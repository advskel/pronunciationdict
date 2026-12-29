import Testing

/// Tests of a word typed with or without its accent among the words of a phrase (REQ-WF-5, D-460,
/// D-508).
@Suite(.timeLimit(.minutes(1)))
internal struct LookupAccentTests {
    /// An entry of the stand-in dictionary.
    private typealias Item = StandInDictionary.Item

    @Test(arguments: [true, false])
    internal func `D-460 D-508 a word typed without its accent takes the entry that has it`(
        nameFirst: Bool
    ) async throws {
        let pate = Item(.name, "Pate", "peɪt")
        let accented = Item(.word, "pâté", "pɑˈteɪ")
        let duck = Item(.word, "duck", "dʌk")
        let items = nameFirst ? [duck, pate, accented] : [duck, accented, pate]
        #expect(try await StandInDictionary(items).sound("duck pate") == "ˈdʌk pɑˈteɪ")
        #expect(try await StandInDictionary(items).sound("pate duck") == "pɑˈteɪ ˈdʌk")
    }

    @Test(arguments: [true, false])
    internal func `D-460 D-508 a word typed with its accent takes only the entry that has it`(
        plainFirst: Bool
    ) async throws {
        let pate = Item(.word, "pate", "peɪt")
        let accented = Item(.word, "pâté", "pɑˈteɪ")
        let duck = Item(.word, "duck", "dʌk")
        let items = plainFirst ? [duck, pate, accented] : [duck, accented, pate]
        let dictionary = StandInDictionary(items)
        #expect(try await dictionary.sound("duck pâté") == "ˈdʌk pɑˈteɪ")
        #expect(try await dictionary.sound("Duck Pâté") == "ˈdʌk pɑˈteɪ")
    }
}
