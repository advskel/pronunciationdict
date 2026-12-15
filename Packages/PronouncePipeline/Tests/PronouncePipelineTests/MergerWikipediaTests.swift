import PronounceKit
import Testing

@testable import PronouncePipeline

/// Tests of the merge's handling of Wikipedia's records (D-158, D-160).
internal struct MergerWikipediaTests {
    @Test
    internal func `D-158 a pronunciation keeps the reference of every record that gives it`()
        throws
    {
        let pron = [RecordPronunciation(ipa: "kɑtʃ")]
        let records = [
            try Record(
                spelling: "Koch",
                kind: .name,
                pronunciations: pron,
                reference: "Koch (surname)"
            ),
            try Record(
                spelling: "Koch",
                kind: .name,
                pronunciations: pron,
                reference: "Koch (given name)"
            ),
            try Record(spelling: "Koch", kind: .name, pronunciations: pron),
        ]
        let sources = [
            PipelineConstants.wikipedia, PipelineConstants.wikipedia, PipelineConstants.misakiGold,
        ]
        let result = try MergeFixture.merge(
            zip(sources, records).map { SourcedRecord(source: $0.0, record: $0.1) })
        let entry = try #require(MergeFixture.entry(result, "Koch", .name))
        let references = entry.pronunciations.first?.references ?? []
        #expect(
            references == [
                SourceReference(source: PipelineConstants.wikipedia, text: "Koch (given name)"),
                SourceReference(source: PipelineConstants.wikipedia, text: "Koch (surname)"),
            ])
    }

    @Test
    internal func `D-157 a Wikipedia person keeps its title as context and reference`() throws {
        let record = try Record(
            spelling: "Koch",
            kind: .person,
            pronunciations: [RecordPronunciation(ipa: "kɑtʃ")],
            context: "Ed Koch",
            detail: "Mayor",
            reference: "Ed Koch"
        )
        let result = try MergeFixture.merge([
            SourcedRecord(source: PipelineConstants.wikipedia, record: record)
        ])
        let entry = try #require(result.entries.first?.entry)
        #expect(entry.context == "Ed Koch")
        #expect(entry.pronunciations.first?.references.map(\.text) == ["Ed Koch"])
        #expect(entry.pronunciations.first?.confidence == PipelineConstants.wikipediaConfidence)
    }
}
