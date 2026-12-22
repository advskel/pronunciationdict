import Testing

@testable import PronounceKit

/// Tests of the kinds (P-ENT-1).
internal struct EntryKindTests {
    @Test
    internal func `P-ENT-1 the kinds and their codes, in display order`() {
        let codes = [
            "word", "name", "place", "person", "brand", "organization", "fiction", "myth",
            "title", "medicine", "science", "language", "topic",
        ]
        #expect(EntryKind.allCases.sorted().map(\.code) == codes)
        #expect(codes.compactMap(EntryKind.init(code:)).sorted() == EntryKind.allCases.sorted())
        #expect(EntryKind(code: "loanword") == nil)
        #expect(EntryKind.word < .topic)
        #expect(!(EntryKind.place < .name))
    }

    @Test
    internal func `D-395 every kind but a word and a name may have a context`() {
        let without = Set(EntryKind.allCases.filter { !$0.allowsContext })
        #expect(without == [.word, .name])
    }

    @Test
    internal func `D-395 a record of a place, person, organization, or topic needs a context`() {
        let needing = Set(EntryKind.allCases.filter(\.needsContextInRecord))
        #expect(needing == [.place, .person, .organization, .topic])
    }
}
