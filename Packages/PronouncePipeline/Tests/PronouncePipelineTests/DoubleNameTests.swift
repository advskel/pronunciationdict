import PronounceKit
import Testing

@testable import PronouncePipeline

/// Tests of the double names that a hyphen joins, in the list of missing names (D-520).
internal struct DoubleNameTests {
    @Test(arguments: [
        "Sophie-Marie", "Marie-Pierre", "Georges-Émile", "Norberg-Schulz", "Seok-bok",
        "Díaz-Carralero", "Chil-seung", "Abba-Aaron", "Jean\u{2010}Robert",
    ])
    internal func `D-520 each part of a double name is a word, so a hyphen is no fault`(
        spelling: String
    ) {
        #expect(NameFault.fault(of: spelling, key: SpellingKeys.searchKey(spelling)) == nil)
    }

    @Test(arguments: [
        ("Sophie-MarIe", NameFault.capitalInside), ("Marie-SchrderMayra", .capitalInside),
        ("Marie-Soboci\u{C5}ski", .brokenText), ("Marie-Ãœnal", .brokenText),
        ("Marie-Иван", .script), ("Ann-Bnrsl", .noVowel), ("Marie-Annna", .letterThrice),
        ("J-Marie", .short), ("Marie-J.", .script), ("Marie-", .short), ("-Marie", .short),
        ("Anne--Marie", .short),
    ])
    internal func `D-520 a part is tested as a word, and an initial or a letter stays out`(
        spelling: String, fault: NameFault
    ) {
        #expect(NameFault.fault(of: spelling, key: SpellingKeys.searchKey(spelling)) == fault)
    }

    @Test
    internal func `D-520 a double name is asked, and its parts and total are counted as before`() {
        // Two parts of two letters make a name of four; the name's letters are P-GEN-14's.
        #expect(NameFault.fault(of: "Ab-Ba", key: "abba") == nil)
        #expect(NameFault.fault(of: "Ab-B", key: "abb") == .short)
        let long = String(repeating: "Abcde-", count: 5) + "Abcde"
        #expect(NameFault.fault(of: long, key: SpellingKeys.searchKey(long)) == .long)
    }
}
