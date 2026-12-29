import PronounceKit
import Testing

@testable import PronouncePipeline

/// Tests of the edges of what makes a text no name to ask the AI about (D-494, R8-24).
internal struct NameFaultEdgeTests {
    @Test
    internal func `D-494 a capital inside a name after a usual beginning stands only once`() {
        #expect(NameFault.fault(of: "McDonald", key: "mcdonald") == nil)
        #expect(
            NameFault.fault(of: "McDonaLd", key: SpellingKeys.searchKey("McDonaLd"))
                == .capitalInside)
        #expect(
            NameFault.fault(of: "DeLaCruz", key: SpellingKeys.searchKey("DeLaCruz"))
                == .capitalInside)
    }
}
