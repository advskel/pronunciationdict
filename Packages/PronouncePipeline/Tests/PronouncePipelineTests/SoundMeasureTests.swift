import PronounceKit
import Testing

@testable import PronouncePipeline

/// Tests of the measure of our pronunciations (REQ-REV-14).
internal struct SoundMeasureTests {
    /// A measure of *lettuce* against a reviewer's pronunciation.
    ///
    /// - Parameters:
    ///   - reviewers: The reviewer's, or nil when it is ours.
    ///   - sources: The sources of ours.
    /// - Returns: The measure.
    /// - Throws: `EntryError`.
    private static func measure(_ reviewers: String?, sources: [String] = ["cmudict"]) throws
        -> SoundMeasure
    {
        let entry = try SpellingReviewFixture.entry("lettuce", .word, [("ˈlɛtəs", sources)])
        let spelling = SpellingReviewFixture.spelling([entry])
        var answer = SpellingAnswer(key: "lettuce", fingerprint: spelling.group.fingerprint)
        answer.ipa = reviewers
        var measure = SoundMeasure()
        measure.add(spelling, answer: reviewers == nil ? nil : answer)
        return measure
    }

    @Test(arguments: [
        (nil, SoundDistance.same), ("ˈlɛtɪs", .same), ("ˈlɛtəz", .oneOff), ("ˈlitəz", .twoOff),
        ("ləˈtʌs", .twoOff), ("ˈhɛdˌlaɪt", .far),
    ])
    internal func `REQ-REV-14 the four distances`(reviewers: String?, distance: SoundDistance)
        throws
    {
        let measure = try Self.measure(reviewers)
        #expect(measure.groups["all"] == [distance: 1])
        #expect(measure.groups["kind word"] == [distance: 1])
        #expect(measure.groups["popularity 75 or more"] == [distance: 1])
    }

    @Test(arguments: [
        (["generated"], "the AI answers only"), (["cmudict", "generated"], "one source family"),
        (["wiktionary", "cmudict"], "two source families or more"),
    ])
    internal func `REQ-REV-14 the shares by source`(sources: [String], group: String) throws {
        #expect(try Self.measure(nil, sources: sources).groups[group] == [.same: 1])
    }

    @Test
    internal func `REQ-REV-14 the doubtful are listed, the most popular first`() throws {
        var measure = SoundMeasure()
        for (popularity, spelled) in [(5, "rare"), (90, "koch")] {
            let entry = try SpellingReviewFixture.entry(
                spelled, .word, [("kɑtʃ", ["cmudict"]), ("koʊk", ["moby"])])
            let spelling = SpellingReviewFixture.spelling(
                [entry], popularity: popularity, definitions: .empty)
            var answer = SpellingAnswer(key: spelled, fingerprint: spelling.group.fingerprint)
            answer.doubts = ["koʊk"]
            measure.add(spelling, answer: answer)
            for doubt in spelling.doubts(by: answer) {
                measure.list(doubt, fate: popularity == 5 ? .waiting : .right)
            }
        }
        #expect(
            measure.doubtfulText().split(separator: "\n") == [
                "popularity\tspelling\tkind\tcontext\tours\tsources\treviewer\tsecond",
                "90\tkoch\tword\t\tkoʊk\tmoby\tdoubted\tright",
                "5\trare\tword\t\tkoʊk\tmoby\tdoubted\twaiting",
            ])
        // A line of `order` measures no distance.
        #expect(measure.groups.isEmpty)
    }
}
