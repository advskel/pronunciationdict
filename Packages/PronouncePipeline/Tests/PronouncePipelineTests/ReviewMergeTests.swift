import PronounceKit
import Testing

@testable import PronouncePipeline

/// Tests of the review as the merge applies it, with what the descriptions' check does before and
/// after it (REQ-REV-12).
internal struct ReviewMergeTests {
    @Test
    internal func `REQ-REV-12 the merge applies the review last and indexes what it made`() throws {
        let records = [
            try MergeFixture.name("cmudict", "koch", ["kɑtʃ"]),
            try MergeFixture.specific("wikipedia", "Koch", .person, ["koʊk"], context: "Bill Koch"),
        ]
        let before = try MergeFixture.merge(records)
        #expect(before.spellings.orderLines.count == 1 && before.spellings.entries.isEmpty)
        let entries = before.entries.map(\.entry)
        let last = try #require(entries.last)
        let answer = try SpellingReviewFixture.accepted(to: entries) { question in
            #""order": [\#(try SpellingReviewFixture.number(of: last.kind, in: question))]"#
        }
        var merger = Merger(names: MergeFixture.names, wordRanks: [:])
        merger.reviewed.answers = SpellingAnswers([answer], seen: [])
        let asked = try merger.merge(records)
        merger.reviewed.looks = LookAnswers(
            agreed: Dictionary(asked.spellings.proposals.map { ($0.identity, true) }) { $1 })
        let after = try merger.merge(records)
        #expect(after.entries.map(\.entry) == [last] + entries.dropLast())
        #expect(after.entries.map(\.sort) == Array(after.entries.indices))
    }

    @Test
    internal func `REQ-REV-12 a correction of what the review wrote is asked, then made`() throws {
        let records = [
            try MergeFixture.name("cmudict", "koch", ["kɑtʃ"]),
            try MergeFixture.specific("wikipedia", "Koch", .person, ["koʊk"], context: "Bill Koch"),
        ]
        let entries = try MergeFixture.merge(records).entries.map(\.entry)
        let fix = try SpellingReviewFixture.accepted(to: entries) { question in
            let person = try SpellingReviewFixture.number(of: .person, in: question)
            return #""fix": {"m": \#(person), "kind": "place", "detail": "Town in Austria"}"#
        }
        var merger = Merger(names: MergeFixture.names, wordRanks: [:])
        merger.reviewed.answers = SpellingAnswers([fix], seen: [])
        merger.descriptions = DescriptionAnswers(
            contexts: [
                DescriptionAnswer(
                    spelling: "Koch",
                    kind: "place",
                    context: "Bill Koch",
                    description: "Town in Austria",
                    judgment: .corrected,
                    correction: "Town in Germany",
                    link: "https://en.wikipedia.org/wiki/Koch",
                    said: "Wikipedia, Koch: a town in Germany",
                    round: nil
                )
            ],
            searches: []
        )
        var agreed: [String: Bool] = [:]
        let place = { (result: MergeResult) in
            result.entries.map(\.entry).first { $0.kind == .place }
        }
        // The review writes the description, which only then can be corrected.
        for proposal in try merger.merge(records).spellings.proposals {
            agreed[proposal.identity] = true
        }
        merger.reviewed.looks = LookAnswers(agreed: agreed)
        let asked = try merger.merge(records)
        #expect(place(asked)?.detail == "Town in Austria" && place(asked)?.isDetailFromAI == true)
        #expect(asked.descriptions.proposals.map(\.proposed) == ["Town in Germany"])
        #expect(asked.descriptions.stale == 0)
        for proposal in asked.descriptions.proposals {
            agreed[proposal.identity] = true
        }
        merger.reviewed.looks = LookAnswers(agreed: agreed)
        let made = try merger.merge(records)
        #expect(place(made)?.detail == "Town in Germany" && place(made)?.isDetailFromAI == false)
        #expect(made.descriptions.corrected == 1 && made.descriptions.proposals.isEmpty)
    }

    @Test
    internal func `REQ-IDX-5 a name whose sound the review replaced stays in the key list`()
        throws
    {
        let records = [
            try MergeFixture.name("cmudict", "Krejci", ["ˈkɹɛdʒsi"]),
            try MergeFixture.name("generated", "Woldu", ["ˈwoʊldu"]),
        ]
        var merger = Merger(names: MergeFixture.names, wordRanks: [:])
        let said = ["krejci": "ˈkɹeɪtʃi", "woldu": "vɔlˈdʌ"]
        let answers = try merger.merge(records).entries.map(\.entry).map { entry in
            let question = SpellingReviewFixture.spelling([entry]).question
            var answer = SpellingAnswer(
                key: SpellingKeys.searchKey(entry.spelling), fingerprint: question.fingerprint)
            answer.ipa = said[answer.key]
            return answer
        }
        merger.reviewed.answers = SpellingAnswers(answers, seen: [])
        let asked = try merger.merge(records).spellings.soundLines.map(\.question)
        #expect(asked.count == 2)
        merger.reviewed.sounds = SoundAnswers(
            asked.map { question in
                SoundAnswer(
                    identity: question.identity,
                    spelling: question.spelling,
                    right: [question.proposed].compactMap(\.self),
                    own: nil
                )
            })
        let made = try merger.merge(records)
        #expect(
            made.entries.map(\.entry.pronunciations.first?.ipa) == ["ˈkɹeɪtʃi", "vɔlˈdʌ"])
        let areAllFromAI = made.entries.allSatisfy(\.entry.isGeneratedOnly)
        #expect(areAllFromAI)
        // Both have the AI's sound alone now, but a dictionary gave the name Krejci.
        #expect(made.searchKeys.filter(\.isListed).map(\.key) == ["krejci"])
    }
}
