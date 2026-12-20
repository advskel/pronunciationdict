import Foundation
import Testing

@testable import PronouncePipeline

/// Tests of how `evaluate --source` scores a dictionary source on its own, and of the report's
/// halves, names, head-to-head counts, and items left out (D-296 to D-298).
internal struct EvaluationSourceRunTests {
    /// The item *gnocchi*, one of the examples of Apple's model's instructions (D-297).
    private static let gnocchi = EvaluationFixture.line(
        "gnocchi", prons: [EvaluationFixture.pron("ˈnɑki")], category: "loanword")

    /// A repository with the three items and two sources' records.
    ///
    /// - Returns: The repository.
    /// - Throws: An error if a file cannot be written.
    private static func root() throws -> TemporaryRoot {
        let root = try TemporaryRoot()
        let set = [EvaluationFixture.peabody, EvaluationFixture.lead, gnocchi]
        try root.write(
            Data((set.joined(separator: "\n") + "\n").utf8),
            to: PipelineConstants.evaluationSetPath)
        let wiktionary = [
            #"{"spelling": "peabody", "kind": "word", "prons": [{"ipa": "ˈpibɑdi"}]}"#,
            #"{"spelling": "Peabody", "kind": "place", "context": "Peabody, Massachusetts", "#
                + #""prons": [{"ipa": "ˈpibədi"}]}"#,
            #"{"spelling": "lead", "kind": "word", "prons": [{"ipa": "lɛd"}]}"#,
            #"{"spelling": "zebra", "kind": "word", "prons": [{"ipa": "ˈzibɹə"}]}"#,
        ]
        let cmudict = [
            #"{"spelling": "peabody", "kind": "word", "prons": [{"ipa": "ˈpibɑdi"}]}"#,
            #"{"spelling": "gnocchi", "kind": "word", "prons": [{"ipa": "ˈnɑki"}]}"#,
        ]
        for (code, lines) in [("wiktionary", wiktionary), ("cmudict", cmudict)] {
            try root.write(
                Data((lines.joined(separator: "\n") + "\n").utf8),
                to: PipelineConstants.workFolder + "/\(code).jsonl")
        }
        return root
    }

    @Test
    internal func `D-296 a source's answer is its own records picked as D-291 picks`() throws {
        let root = try Self.root()
        let runner = EvaluationRunner(root: root.url, date: "2026-12-18")
        _ = try runner.evaluate(source: "wiktionary")
        let printed = try runner.evaluate(source: "cmudict")
        #expect(printed.suffix(2) == ["cmudict: 0 of 2 exact", "wiktionary: 2 of 2 exact"])
        let folder = PipelineConstants.evaluationResultsFolder + "/2026-12-18/"
        let answers = try #require(root.text(folder + "wiktionary.jsonl"))
        // The place record is kept, not the word's that comes first.
        #expect(answers.contains(#""answer": [{"spelling": "Peabody", "kind": "place""#))
        #expect(!answers.contains("zebra"))
        let table = try #require(root.text(folder + "cmudict.tsv"))
        #expect(table.contains("same-spelling\tmisleading\tlead\tword\t\t\t0\t0\t0\t1"))
        #expect(throws: PipelineError.self) { try runner.evaluate(source: "voa") }
        #expect(throws: (any Error).self) { try EvaluateCommand.parse(["--source", "override"]) }
        #expect(throws: (any Error).self) {
            try EvaluateCommand.parse(["--source", "cmudict", "--engine", "small-model"])
        }
        _ = try EvaluateCommand.parse(["--source", "cmudict"])
    }

    @Test
    internal func `D-297 D-298 the report leaves examples out and adds halves and names`() throws {
        let root = try Self.root()
        let runner = EvaluationRunner(root: root.url, date: "2026-12-18")
        _ = try runner.evaluate(source: "wiktionary")
        _ = try runner.evaluate(source: "cmudict")
        let report = try #require(
            root.text(PipelineConstants.evaluationResultsFolder + "/2026-12-18/report.md"))
        // gnocchi is counted in no row: two items, one answered by cmudict.
        #expect(
            report.contains(
                "| All items | 2 | 0 (0.0%) | 1 (50.0%) | 1 (50.0%) | 1 (50.0%) | 0 (0.0%) |"))
        #expect(
            report.contains(
                "| All items | 2 | 2 (100.0%) | 2 (100.0%) | 2 (100.0%) | 0 (0.0%) | 2 (100.0%) |"))
        #expect(report.contains("| Names | 1 |"))
        #expect(report.contains("| Half: misleading | 2 |"))
        #expect(report.contains("| Half: list | 0 |"))
        #expect(report.contains("| gnocchi | exact | no answer |"))
        // Only Peabody is answered by both, with different sounds: Wiktionary's is exact.
        #expect(
            report.contains(
                "Items both answer with different sounds: 1. Exact: wiktionary alone 1, "
                    + "cmudict alone 0, both 0, neither 0."))
        #expect(
            EvaluationReport.isLeftOut(
                try #require(try EvaluationFixture.items([Self.gnocchi]).first)))
    }

    @Test
    internal func `D-295 the generator's record lines are each item's answer, checked`() throws {
        let root = try Self.root()
        let file = root.url.appendingPathComponent("chunk-1.jsonl")
        let lines = [
            #"{"spelling": "Peabody", "kind": "place", "context": "Peabody, Massachusetts", "#
                + #""prons": [{"ipa": "ˈpiːbədi"}]}"#,
            "not a record",
            #"{"spelling": "lead", "kind": "word", "prons": [{"ipa": "lid"}], "respelling": "x"}"#,
            #"{"spelling": "gnocchi", "kind": "word", "prons": [{"ipa": "ˈnoθərz"}]}"#,
        ]
        try Data((lines.joined(separator: "\n") + "\n").utf8).write(to: file)
        let printed = try EvaluationRunner(root: root.url, date: "2026-12-18")
            .evaluate(recordLines: file, name: "generator")
        #expect(printed.last == "generator: 2 of 2 exact")
        let table = try #require(
            root.text(PipelineConstants.evaluationResultsFolder + "/2026-12-18/generator.tsv"))
        // General IPA is read as any answer is; an unreadable one is no answer.
        #expect(table.contains("\tPeabody\tplace\tPeabody, Massachusetts\tˈpibədi\t1"))
        #expect(table.contains("\tgnocchi\tword\t\t\t0\t0\t0\t1"))
        _ = try EvaluateCommand.parse(["--records", "x.jsonl", "--name", "generator"])
    }

    @Test
    internal func `D-364 the head-to-head counts each alone, both, and neither`() throws {
        let root = try Self.root()
        // cmudict answers lead as lid, Wiktionary as lɛd: both are accepted, with other sounds.
        try root.write(
            Data(
                (#"{"spelling": "lead", "kind": "word", "prons": [{"ipa": "lid"}]}"# + "\n").utf8),
            to: PipelineConstants.workFolder + "/cmudict.jsonl")
        let runner = EvaluationRunner(root: root.url, date: "2026-12-18")
        _ = try runner.evaluate(source: "wiktionary")
        _ = try runner.evaluate(source: "cmudict")
        let report = try #require(
            root.text(PipelineConstants.evaluationResultsFolder + "/2026-12-18/report.md"))
        #expect(
            report.contains(
                "Items both answer with different sounds: 1. Exact: wiktionary alone 0, "
                    + "cmudict alone 0, both 1, neither 0."))
    }

    @Test
    internal func `D-297 the printed counts and the rejected answers leave the examples out`()
        throws
    {
        let root = try Self.root()
        let file = root.url.appendingPathComponent("chunk-1.jsonl")
        // gnocchi, an example of Apple's model's instructions, fails the checks of `08` §1.
        let lines = [
            #"{"spelling": "lead", "kind": "word", "prons": [{"ipa": "lid"}]}"#,
            #"{"spelling": "gnocchi", "kind": "word", "prons": [{"ipa": "ˈn!ki"}]}"#,
        ]
        try Data((lines.joined(separator: "\n") + "\n").utf8).write(to: file)
        let printed = try EvaluationRunner(root: root.url, date: "2026-12-18")
            .evaluate(recordLines: file, name: "generator")
        #expect(printed.last == "generator: 1 of 2 exact")
        let report = try #require(
            root.text(PipelineConstants.evaluationResultsFolder + "/2026-12-18/report.md"))
        #expect(
            report.contains("Answers rejected by the checks of `08` §1, counted as no answer: 0."))
        let table = try #require(
            root.text(PipelineConstants.evaluationResultsFolder + "/2026-12-18/generator.tsv"))
        #expect(table.contains("\tgnocchi\tword\t\t\t0\t0\t0\t1"))
    }
}
