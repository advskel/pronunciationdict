import Testing

@testable import PronouncePipeline

/// Tests of looking spellings up in the name lists (D-108, REQ-ENT-6).
internal struct NameListsTests {
    @Test
    internal func `D-108 letters alone, but never a possessive, clipped word, or abbreviation`() {
        let names = NameLists(
            surnames: [
                NameListEntry(name: "ONEAL", rank: 7, count: 1),
                NameListEntry(name: "ALLS", rank: 9, count: 1),
                NameListEntry(name: "BOUT", rank: 9, count: 1),
                NameListEntry(name: "AM", rank: 9, count: 1),
                NameListEntry(name: "DELACRUZ", rank: 3, count: 1),
                NameListEntry(name: "ONEAL", rank: 5, count: 1),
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
    internal func `REQ-ENT-6 the detail says which lists know the name`() {
        #expect(NameRanks(surname: 1, given: nil).detail == "surname")
        #expect(NameRanks(surname: nil, given: 1).detail == "given name")
        #expect(NameRanks(surname: 9, given: 4).detail == "surname and given name")
        #expect(NameRanks(surname: 9, given: 4).best == 4)
        #expect(NameRanks().detail == nil)
    }
}
