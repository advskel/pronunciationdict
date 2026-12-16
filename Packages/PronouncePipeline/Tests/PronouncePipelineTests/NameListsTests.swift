import Testing

@testable import PronouncePipeline

/// Tests of looking spellings up in the name lists (D-108, D-229, REQ-ENT-6).
internal struct NameListsTests {
    @Test
    internal func `D-108 letters alone, but never a possessive, clipped word, or abbreviation`() {
        let names = NameLists(
            surnames: [
                NameListEntry(name: "ONEAL", rank: 7),
                NameListEntry(name: "ALLS", rank: 9),
                NameListEntry(name: "BOUT", rank: 9),
                NameListEntry(name: "AM", rank: 9),
                NameListEntry(name: "DELACRUZ", rank: 3),
                NameListEntry(name: "ONEAL", rank: 5),
            ],
            givenNames: [])
        #expect(names.ranks(of: "o'neal")?.surname == 5)
        #expect(names.ranks(of: "O’Neal")?.surname == 5)
        #expect(names.ranks(of: "De La Cruz")?.surname == 3)
        #expect(names.ranks(of: "all's") == nil)
        #expect(names.ranks(of: "alls'") == nil)
        #expect(names.ranks(of: "'bout") == nil)
        #expect(names.ranks(of: "a.m.") == nil)
        #expect(names.ranks(of: "") == nil)
        #expect(names.ranks(of: "smith") == nil)
    }

    @Test
    internal func `D-108 every apostrophe of P-KEY-2 marks a possessive or a clipped word (R1-2)`()
    {
        let names = NameLists(
            surnames: [
                NameListEntry(name: "ALLS", rank: 9), NameListEntry(name: "BOUT", rank: 9),
                NameListEntry(name: "WALKIN", rank: 9), NameListEntry(name: "ONEAL", rank: 5),
            ],
            givenNames: [])
        // The six apostrophes of P-KEY-2, written out from `00`.
        for apostrophe in ["'", "\u{2019}", "\u{2018}", "\u{02BC}", "`", "\u{00B4}"] {
            #expect(names.ranks(of: "all\(apostrophe)s") == nil, "\(apostrophe)")
            #expect(names.ranks(of: "alls\(apostrophe)") == nil, "\(apostrophe)")
            #expect(names.ranks(of: "\(apostrophe)bout") == nil, "\(apostrophe)")
            #expect(names.ranks(of: "walkin\(apostrophe)") == nil, "\(apostrophe)")
            // Inside a name it is only folded away.
            #expect(names.ranks(of: "o\(apostrophe)neal")?.surname == 5, "\(apostrophe)")
        }
        // Without an apostrophe each is found, so the apostrophe is what stops the lookup.
        #expect(names.ranks(of: "alls")?.surname == 9)
        #expect(names.ranks(of: "bout")?.surname == 9)
        #expect(names.ranks(of: "walkin")?.surname == 9)
        // And so does P-KEY-2's period.
        #expect(names.ranks(of: "walkin.") == nil)
    }

    @Test
    internal func `REQ-ENT-6 the detail says which lists know the name`() {
        #expect(NameRanks(surname: 1, given: nil).detail == "surname")
        #expect(NameRanks(surname: nil, given: 1).detail == "given name")
        #expect(NameRanks(surname: 9, given: 4).detail == "surname and given name")
        #expect(NameRanks(surname: 9, given: 4).best == 4)
        #expect(NameRanks().detail == nil)
    }

    @Test
    internal func `D-229 a name is found by its alternate key and past a period inside it`() {
        let names = NameLists(
            surnames: MergeFixture.ranked(["MOEBIUS", "STJOHN", "AM", "CO", "USA", "SHEFF"]),
            givenNames: [])
        // The Census writes ö as OE; the search key of Möbius is mobius (REQ-KEY-1, REQ-KEY-3).
        #expect(names.ranks(of: "Möbius")?.surname == 1)
        #expect(names.ranks(of: "Mobius") == nil)
        // A period that ends a word inside a name does not stop the lookup.
        #expect(names.ranks(of: "St. John")?.surname == 2)
        #expect(names.ranks(of: "St John")?.surname == 2)
        // An abbreviation is still never a name (D-108): a period ends it or stands before a
        // letter.
        for abbreviation in ["a.m.", "a.m", "co.", "Co.", "u.s.a.", "U.S.A", "Sheff."] {
            #expect(names.ranks(of: abbreviation) == nil, "\(abbreviation)")
        }
    }
}
