import Testing

@testable import PronouncePipeline

/// Tests of the edges of the name lists as the merge looks spellings up in them (REQ-MRG-14,
/// R8-24).
internal struct NameListsEdgeTests {
    @Test
    internal func `REQ-MRG-14 of two surnames with one key the more common one's share is kept`() {
        let names = NameLists(
            surnames: [
                NameListEntry(name: "NG", rank: 10, asianShare: 0.9),
                NameListEntry(name: "Ng", rank: 20, asianShare: 0.1),
            ],
            givenNames: [])
        #expect(names.ranks(of: "Ng")?.asianShare == 0.9)
        #expect(names.ranks(of: "Ng")?.surname == 10)
    }
}
