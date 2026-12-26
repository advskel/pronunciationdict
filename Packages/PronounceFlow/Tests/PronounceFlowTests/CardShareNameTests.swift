import PronounceKit
import Testing

@testable import PronounceFlow

/// Tests of a surname that is also a word in small letters, which keeps to its own card
/// (REQ-UI-9, D-498).
internal struct CardShareNameTests {
    /// The IPA of each card's pronunciations.
    ///
    /// - Parameter cards: The cards.
    /// - Returns: The IPA, card by card.
    private static func sounds(_ cards: [EntryCard]) -> [[String]] {
        cards.map { $0.pronunciations.map(\.ipa) }
    }

    @Test
    internal func `REQ-UI-9 a surname stays off the card of a word in small letters (yang)`()
        throws
    {
        let yang = try [
            TestEntries.said("yang", .word, ["jæŋ", "jeɪŋ"]),
            TestEntries.said("Yang", .name, ["jɑŋ", "jæŋ"], "", detail: "surname"),
        ]
        let small = TestEntries.cards(yang, typed: "yang")
        #expect(Self.sounds(small) == [["jæŋ", "jeɪŋ"], ["jɑŋ", "jæŋ"]])
        #expect(small.map(\.lines) == [["Word"], ["Name · surname"]])
        // Typed with its capital, the surname comes first, and nothing is lost.
        let capital = TestEntries.cards(yang, typed: "Yang")
        #expect(Self.sounds(capital) == [["jɑŋ", "jæŋ"], ["jæŋ", "jeɪŋ"]])
        #expect(capital.map(\.spelling) == ["Yang", "yang"])
        // REQ-USR-2: a favorite's copy of either makes the same card.
        for card in small {
            #expect(TestEntries.cards(card.entries, typed: "yang").map(\.lines) == [card.lines])
        }
    }

    @Test
    internal func `REQ-UI-9 a surname is on a card that a person has a part in (villa)`() throws {
        let villa = try [
            TestEntries.said("villa", .word, ["ˈvɪlə"]),
            TestEntries.said("Villa", .name, ["ˈviə", "ˈvɪlə"], "", detail: "surname"),
        ]
        #expect(
            Self.sounds(TestEntries.cards(villa, typed: "villa")) == [
                ["ˈvɪlə"], ["ˈviə", "ˈvɪlə"],
            ])
        let person = try TestEntries.said("Villa", .person, ["ˈvɪlə"], "Joy Villa")
        #expect(
            TestEntries.cards(villa + [person], typed: "Villa").map(\.lines) == [
                ["Name · surname"], ["Word", "Name · surname", "Person · Joy Villa"],
            ])
    }

    @Test
    internal func `REQ-UI-9 another spelling of a surname stays with it (T'ang)`() throws {
        let tang = try [
            TestEntries.said("tang", .word, ["tæŋ"]),
            TestEntries.said("T'ang", .name, ["tæŋ"], "", detail: "surname"),
            TestEntries.said("Tang", .name, ["tɑŋ", "tæŋ"], "", detail: "surname"),
        ]
        #expect(TestEntries.cards(tang, typed: "tang").map(\.spelling) == ["tang", "Tang"])
    }

    @Test
    internal func `REQ-UI-9 a name keeps its sounds in their order (vivat)`() throws {
        let vivat = try [
            TestEntries.said("vivat", .word, ["ˈviˌvɑt", "ˈvaɪˌvæt"]),
            TestEntries.said("Vivat", .name, ["wɪˈwɑt", "ˈvivɑt"]),
        ]
        #expect(
            Self.sounds(TestEntries.cards(vivat, typed: "vivat")) == [
                ["ˈviˌvɑt", "ˈvaɪˌvæt"], ["wɪˈwɑt", "ˈvivɑt"],
            ])
    }
}
