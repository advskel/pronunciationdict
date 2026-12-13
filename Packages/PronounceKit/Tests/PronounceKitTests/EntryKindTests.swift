import Testing

@testable import PronounceKit

/// Tests of the kinds (P-ENT-1).
internal struct EntryKindTests {
    @Test
    internal func `P-ENT-1 the kinds and their codes, in display order`() {
        let codes = ["word", "name", "place", "person", "organization", "topic"]
        #expect(EntryKind.allCases.sorted().map(\.code) == codes)
        #expect(codes.compactMap(EntryKind.init(code:)).sorted() == EntryKind.allCases.sorted())
        #expect(EntryKind(code: "loanword") == nil)
        #expect(EntryKind.word < .topic)
        #expect(!(EntryKind.place < .name))
    }

    @Test
    internal func `A-1 only a place, person, organization, or topic is specific`() {
        let specific = Set(EntryKind.allCases.filter(\.isSpecific))
        #expect(specific == [.place, .person, .organization, .topic])
    }
}
