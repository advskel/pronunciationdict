import PronounceKit
import Testing

@testable import PronounceFlow

/// Tests of the edges of how an entry answers a query of several words (REQ-FLOW-11, D-489,
/// R8-24).
internal struct QueryMatchEdgeTests {
    @Test
    internal func `REQ-FLOW-11 a person's name typed with its suffix is named so`() throws {
        let entry = try TestEntries.said(
            "Downey Jr.", .person, ["ˈdaʊni"], "Robert John Downey Jr.")
        #expect(QueryMatch.of(entry, to: SpellingKeys.tokens("robert downey jr")) == .namedSo)
    }
}
