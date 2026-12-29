import Testing

@testable import PronouncePipeline

/// Tests of the edges of how the counts of the names add up (D-496, R8-24).
internal struct NameTallyEdgeTests {
    @Test
    internal func `D-496 a name that one file lists stays listed when counts are added`() {
        var listed = NameTally.Count(people: 1, isListed: true)
        listed.add(NameTally.Count(people: 2, isListed: false))
        #expect(listed.isListed && listed.people == 3)
        var other = NameTally.Count(people: 1, isListed: false)
        other.add(NameTally.Count(people: 2, isListed: true))
        #expect(other.isListed)
    }
}
