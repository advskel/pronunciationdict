import Foundation
import PronounceKit
import Testing

@testable import PronouncePipeline

/// Tests of `review-evidence` and of the lists it feeds, on a small repository (REQ-REV-8,
/// REQ-REV-9).
internal struct ReviewEvidenceTests {
    /// A repository with a dictionary, a snapshot of Wikipedia, and an extract of Wiktionary.
    ///
    /// - Returns: The repository.
    /// - Throws: An error if a file cannot be written.
    private static func root() throws -> TemporaryRoot {
        let root = try TemporaryRoot()
        try EvidenceFixture.write(
            [
                EvidenceFixture.entry("Zuoz", .place, "Village in Switzerland"),
                EvidenceFixture.entry("Arlberg", .place, "Mountain pass in Austria"),
                EvidenceFixture.article("Ed Koch", .person, "Mayor"),
            ],
            to: root)
        let snapshot = try GzipWriter.gzip(
            Data(
                (EvidenceFixture.answer([
                    EvidenceFixture.page("Arlberg", "'''Arlberg''' is a mountain pass in Austria."),
                    EvidenceFixture.missing("Zuoz"),
                ]) + "\n").utf8))
        let extract = try GzipWriter.gzip(
            EvidenceFixture.defined("Arlberg", "name", [#"{"glosses": ["A massif."]}"#])
                + Data("\n".utf8))
        try root.writeManifest([
            "wikipedia_evidence": ("e.jsonl.gz", snapshot), "wiktionary": ("w.jsonl.gz", extract),
        ])
        try root.write(snapshot, to: "data/raw/wikipedia_evidence/e.jsonl.gz")
        try root.write(extract, to: "data/raw/wiktionary/w.jsonl.gz")
        return root
    }

    /// Runs `review-evidence`.
    ///
    /// - Parameter root: The repository.
    /// - Throws: The command's error.
    private static func run(_ root: TemporaryRoot) async throws {
        let command = try #require(
            try PipelineTool.parseAsRoot(["review-evidence", "--root", root.url.path])
                as? ReviewEvidenceCommand)
        try await command.run()
    }

    @Test
    internal func `REQ-REV-9 what no accepted answer covers is asked, most popular first`()
        async throws
    {
        let root = try Self.root()
        try await Self.run(root)
        let questions = root.url.appendingPathComponent(ReviewList.contexts.questionsPath)
        let lines: [ContextLine] = try CategoryLines.read(questions, path: "q")
        #expect(
            lines.map { $0.line(number: 1) } == [
                "1 | Zuoz | place | Village in Switzerland",
                "1 | Arlberg | place | Mountain pass in Austria | 1 Wikipedia, Arlberg: Arlberg is "
                    + "a mountain pass in Austria. | 2 Wiktionary, proper noun: A massif.",
            ])
        #expect(root.text(PipelineConstants.evidencePath)?.isEmpty == false)
        #expect(root.text(PipelineConstants.definitionsPath)?.isEmpty == true)
        #expect(root.text(ReviewList.search.questionsPath)?.isEmpty == true)
        // An open answer sends its line to `search`; a confirmed one is asked no more.
        let kept = { (line: ContextLine, answer: DescriptionJudgment, link: String?) in
            DescriptionAnswer.checked(
                line.question, judgment: answer, correction: nil, link: link, said: nil)
        }
        let answers = [
            kept(lines[0], .open, nil), kept(lines[1], .confirmed, "https://example.org"),
        ]
        .compactMap(\.self)
        try root.write(
            Data(CategoryLines.text(of: answers).utf8), to: "data/review/contexts-1.jsonl")
        try await Self.run(root)
        // Wikipedia has no more on Zuoz, so nothing is asked of `contexts` again.
        #expect(root.text(ReviewList.contexts.questionsPath)?.isEmpty == true)
        let searches: [SearchLine] = try CategoryLines.read(
            root.url.appendingPathComponent(ReviewList.search.questionsPath), path: "s")
        #expect(searches.map(\.subject) == ["Zuoz"])
        // `search` has no hidden lines, so a chunk needs none.
        let made = try ReviewRunner<SearchLine>(root: root.url, list: .search).run(count: 1)
        #expect(made.first == "search-1: 1 lines (1 and 0 hidden)")
        // A search that settles nothing is not made twice.
        try root.write(
            Data(CategoryLines.text(of: [answers[0]]).utf8), to: "data/review/search-1.jsonl")
        try await Self.run(root)
        #expect(root.text(ReviewList.search.questionsPath)?.isEmpty == true)
    }

    @Test
    internal func `REQ-REV-8 one left open is asked again with more evidence, then searched`()
        async throws
    {
        let root = try Self.root()
        // The first round shows its first paragraph alone.
        let text = "'''Arlberg''' is a massif in Europe.\n\nIts pass is in Austria, a country."
        let snapshot = try GzipWriter.gzip(
            Data((EvidenceFixture.answer([EvidenceFixture.page("Arlberg", text)]) + "\n").utf8))
        let extract = try GzipWriter.gzip(
            EvidenceFixture.defined("Arlberg", "name", [#"{"glosses": ["A massif."]}"#])
                + Data("\n".utf8))
        try root.writeManifest([
            "wikipedia_evidence": ("e.jsonl.gz", snapshot), "wiktionary": ("w.jsonl.gz", extract),
        ])
        try root.write(snapshot, to: "data/raw/wikipedia_evidence/e.jsonl.gz")
        let entry = try #require(
            DescribedEntry(
                EvidenceFixture.entry("Arlberg", .place, "Mountain pass in Austria"), popularity: 1)
        )
        for (round, again, searched) in [(nil, 1, 0), (EvidenceRound.closer, 0, 1)] {
            var open = try #require(
                DescriptionAnswer.checked(
                    DescriptionQuestion(entry),
                    judgment: .open,
                    correction: nil,
                    link: nil,
                    said: nil
                ))
            open.round = round
            try root.write(
                Data(CategoryLines.text(of: [open]).utf8), to: "data/review/contexts-1.jsonl")
            try await Self.run(root)
            let asked: [ContextLine] = try CategoryLines.read(
                root.url.appendingPathComponent(ReviewList.contexts.questionsPath), path: "q")
            let closer = asked.filter { $0.round == .closer }
            #expect(closer.count == again)
            #expect(closer.allSatisfy { $0.line(number: 1).contains("further on: Its pass is") })
            let searches: [SearchLine] = try CategoryLines.read(
                root.url.appendingPathComponent(ReviewList.search.questionsPath), path: "s")
            #expect(searches.count == searched)
        }
    }

    @Test
    internal func `REQ-SRC-1 a snapshot that is not the pinned one is refused`() async throws {
        let root = try Self.root()
        try root.write(Data("x".utf8), to: "data/raw/wikipedia_evidence/e.jsonl.gz")
        await #expect(throws: PipelineError.self) { try await Self.run(root) }
    }
}
