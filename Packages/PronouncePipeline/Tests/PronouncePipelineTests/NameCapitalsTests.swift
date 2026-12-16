import Testing

@testable import PronouncePipeline

/// Tests of capitalizing names that no case-aware source spells (D-107, P-ENT-7).
internal struct NameCapitalsTests {
    @Test
    internal func `D-107 each word, and after O', D', and Mc, takes a capital`() {
        #expect(NameCapitals.capitalized("adams") == "Adams")
        #expect(NameCapitals.capitalized("o'neal") == "O'Neal")
        #expect(NameCapitals.capitalized("o’neal") == "O’Neal")
        #expect(NameCapitals.capitalized("d'amico") == "D'Amico")
        #expect(NameCapitals.capitalized("mcadams") == "McAdams")
        #expect(NameCapitals.capitalized("macdonald") == "Macdonald")
        #expect(NameCapitals.capitalized("smith-jones") == "Smith-Jones")
        #expect(NameCapitals.capitalized("jean baptiste") == "Jean Baptiste")
        #expect(NameCapitals.capitalized("mc") == "Mc")
        #expect(NameCapitals.capitalized("o") == "O")
        #expect(NameCapitals.capitalized("").isEmpty)
    }

    @Test
    internal func `P-ENT-7 a prefix is found with every apostrophe of P-KEY-2 (R1-2)`() {
        // The apostrophes of P-KEY-2, written out from `00`: the six, the ʻokina (D-164), and
        // ʾ, ʿ, and ʽ, which D-213 folds as D-164 does the ʻokina, so they are apostrophes here
        // too (REQ-PIPE-4). Each stays as written.
        let apostrophes = [
            "'", "\u{2019}", "\u{2018}", "\u{02BC}", "`", "\u{00B4}", "\u{02BB}", "\u{02BE}",
            "\u{02BF}", "\u{02BD}",
        ]
        for apostrophe in apostrophes {
            #expect(
                NameCapitals.capitalized("o\(apostrophe)neal") == "O\(apostrophe)Neal",
                "\(apostrophe)")
            #expect(
                NameCapitals.capitalized("d\(apostrophe)amico") == "D\(apostrophe)Amico",
                "\(apostrophe)")
        }
        // Another mark is no apostrophe, and gives no second capital: the modifier prime ʹ.
        #expect(NameCapitals.capitalized("o\u{02B9}neal") == "O\u{02B9}neal")
        #expect(NameCapitals.capitalized("o-neal") == "O-Neal")
        #expect(NameCapitals.capitalized("o.neal") == "O.neal")
    }
}
