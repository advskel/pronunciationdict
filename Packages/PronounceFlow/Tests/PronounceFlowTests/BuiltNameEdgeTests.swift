import PronounceKit
import Testing

@testable import PronounceFlow

/// Tests of the edges of what a built name goes before (REQ-FLOW-12, D-489, R8-24).
internal struct BuiltNameEdgeTests {
    @Test
    internal func `REQ-FLOW-12 a context with the typed words is not divided`() throws {
        let sushi = try TestEntries.said("Sushi", .brand, ["ˈsuʃi"], "Su Shi")
        #expect(!BuiltName.isDividedOtherwise(sushi, from: "su shi"))
        let plain = try TestEntries.said("Sushi", .brand, ["ˈsuʃi"], "")
        #expect(BuiltName.isDividedOtherwise(plain, from: "su shi"))
    }
}
