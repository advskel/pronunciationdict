import Foundation
import PronounceFallback
import PronounceKit
import Testing

@testable import PronouncePipeline

/// Tests of how `evaluate` scores and keeps an engine's answers (`08` §3).
internal struct EvaluateCommandTests {
    @Test
    internal func `D-291 the record matching kind and context is scored, else kind, else first`()
        throws
    {
        let item = try #require(
            try EvaluationFixture.items([
                EvaluationFixture.line(
                    "Reading",
                    kind: "place",
                    context: "Reading, Pennsylvania",
                    prons: [EvaluationFixture.pron("ˈɹɛdɪŋ")],
                    category: "us-place"
                )
            ]).first)
        let word = #"{"spelling": "reading", "kind": "word", "prons": [{"ipa": "ˈɹidɪŋ"}]}"#
        let place =
            #"{"spelling": "Reading", "kind": "place", "context": "Reading, Pennsylvania", "#
            + #""prons": [{"ipa": "ˈɹɛdɪŋ"}]}"#
        let otherPlace =
            #"{"spelling": "Reading", "kind": "place", "context": "Reading, England", "#
            + #""prons": [{"ipa": "ˈɹɛdəŋ"}]}"#
        #expect(EvaluationOutcome(item: item, answer: [word, place]).score?.isExact == true)
        #expect(EvaluationOutcome(item: item, answer: [word, otherPlace]).answered == "ˈɹɛdəŋ")
        #expect(EvaluationOutcome(item: item, answer: [word]).answered == "ˈɹidɪŋ")
        let original =
            #"{"spelling": "Reading", "kind": "word", "prons": [{"ipa": "ʁɛdiŋ", "#
            + #""lang": "fr", "label": "original"}]}"#
        #expect(EvaluationOutcome(item: item, answer: [original, word]).answered == "ˈɹidɪŋ")
    }

    @Test
    internal func `D-291 an answer that 08 §1 rejects is no answer`() throws {
        let item = try #require(try EvaluationFixture.items([EvaluationFixture.lead]).first)
        let other = #"{"spelling": "bead", "kind": "word", "prons": [{"ipa": "bid"}]}"#
        let rejected = EvaluationOutcome(item: item, answer: [other])
        #expect(rejected.score == nil && rejected.failedCheck)
        let tooMany = Array(
            repeating: #"{"spelling": "lead", "kind": "word", "prons": [{"ipa": "lid"}]}"#, count: 4
        )
        #expect(EvaluationOutcome(item: item, answer: tooMany).failedCheck)
        let silent = EvaluationOutcome(item: item, answer: [])
        #expect(silent.score == nil && !silent.failedCheck)
    }

    @Test
    internal func `REQ-EVAL-4 evaluate keeps an engine's answers, its table, and the report`()
        async throws
    {
        let root = try TemporaryRoot()
        try root.write(
            Data((EvaluationFixture.peabody + "\n" + EvaluationFixture.lead + "\n").utf8),
            to: PipelineConstants.evaluationSetPath)
        let peabody = try Record(
            spelling: "Peabody",
            kind: .word,
            pronunciations: [RecordPronunciation(ipa: "ˈpibɑdi", reviewed: false)]
        )
        let fallback = Fallback(engines: [TableEngine(answers: ["Peabody": [peabody]])])
        let runner = EvaluationRunner(root: root.url, date: "2026-12-18")
        let printed = try await runner.evaluate(name: "small-model", fallback: fallback)
        #expect(printed.last == "small-model: 0 of 2 exact")
        let folder = PipelineConstants.evaluationResultsFolder + "/2026-12-18/"
        let answers = try #require(root.text(folder + "small-model.jsonl"))
        #expect(
            answers.hasPrefix(
                #"{"spelling": "Peabody", "kind": "place", "context": "Peabody, Massachusetts", "#
                    + #""answer": [{"spelling": "Peabody""#
            ))
        #expect(
            answers.contains(#"{"spelling": "lead", "kind": "word", "context": "", "answer": []}"#))
        let report = try #require(root.text(folder + "report.md"))
        #expect(
            report.contains(
                "| Massachusetts place names | 1 | 0 (0.0%) | 1 (100.0%) | 1 (100.0%) | 0 (0.0%) | "
                    + "0 (0.0%) |")
        )
        #expect(
            report.contains(
                "| All items | 2 | 0 (0.0%) | 1 (50.0%) | 1 (50.0%) | 1 (50.0%) | 0 (0.0%) |"))
        let table = try #require(root.text(folder + "small-model.tsv"))
        #expect(
            table.contains(
                "massachusetts-place\tmisleading\tPeabody\tplace\tPeabody, Massachusetts\t"
                    + "ˈpibɑdi\t0\t1\t1\t0"
            ))

        let copy = root.url.appendingPathComponent("phone.jsonl")
        try Data(answers.utf8).write(to: copy)
        let again = try runner.evaluate(answers: copy, name: "apple-model")
        #expect(again.count == 3)
        #expect(try #require(root.text(folder + "report.md")).contains("## apple-model"))
    }

    @Test
    internal func `REQ-FB-1 a query over P-FB-1 goes to no engine in the evaluation either`()
        async throws
    {
        let long = String(repeating: "a", count: Fallback.longestQuery + 1)
        let root = try TemporaryRoot()
        try root.write(
            Data(
                (EvaluationFixture.line(
                    long, prons: [EvaluationFixture.pron("ə")], category: "slang") + "\n").utf8),
            to: PipelineConstants.evaluationSetPath)
        let record = try Record(
            spelling: long, kind: .word, pronunciations: [RecordPronunciation(ipa: "ə")])
        let fallback = Fallback(engines: [TableEngine(answers: [long: [record]])])
        _ = try await EvaluationRunner(root: root.url, date: "2026-12-18")
            .evaluate(name: "small-model", fallback: fallback)
        let answers = root.text(
            PipelineConstants.evaluationResultsFolder + "/2026-12-18/small-model.jsonl")
        #expect(answers?.contains(#""answer": []"#) == true)
    }

    @Test
    internal func `D-272 evaluate refuses Apple's model and unknown engines on the Mac`() throws {
        #expect(EvaluateCommand.refusal("apple-model").contains("--answers"))
        #expect(EvaluateCommand.refusal("gpt").contains("small-model"))
        #expect(throws: (any Error).self) {
            try EvaluateCommand.parse(["--engine", "apple-model"])
        }
        #expect(throws: (any Error).self) { try EvaluateCommand.parse([]) }
        #expect(throws: (any Error).self) {
            try EvaluateCommand.parse(["--engine", "small-model", "--answers", "x"])
        }
        _ = try EvaluateCommand.parse(["--engine", "small-model"])
    }
}
