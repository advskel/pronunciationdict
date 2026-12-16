import PronounceKit
import Testing

@testable import PronouncePipeline

/// Tests of one infobox's tally of kinds for the report (D-167, R2-35).
internal struct InfoboxTallyTests {
    @Test
    internal func `D-167 an infobox that gave two kinds shows both with their counts (R2-35)`() {
        var tally = InfoboxTally()
        tally.add(.organization)
        tally.add(.person)
        tally.add(.person)
        #expect(tally.count == 3)
        #expect(tally.kinds == [.person: 2, .organization: 1])
        // The most given first, whatever the order they came in.
        #expect(tally.kind.code == "person 2, organization 1")
    }
}
