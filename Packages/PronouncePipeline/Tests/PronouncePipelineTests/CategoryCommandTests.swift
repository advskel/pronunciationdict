import Foundation
import PronounceKit
import Testing

@testable import PronouncePipeline

/// Tests of the commands `categories` and `check-categories`, over topics (REQ-CAT-6,
/// REQ-PIPE-3).
internal struct CategoryCommandTests {
    /// A question about a topic.
    ///
    /// - Parameter spelling: Its spelling and its context.
    /// - Returns: The question.
    private static func topic(_ spelling: String) -> CategoryQuestion {
        CategoryQuestion(
            list: .topicEntries,
            key: spelling.lowercased(),
            spelling: spelling,
            context: spelling,
            sounds: ["lid"],
            known: [],
            popularity: 1
        )
    }

    /// A repository with the instructions, two topics to ask, and ten hidden ones.
    ///
    /// - Returns: The repository.
    /// - Throws: An error when a file cannot be written.
    private static func root() throws -> TemporaryRoot {
        let root = try TemporaryRoot()
        try root.write(
            Data("# I\n\nVersion 4, December 21, 2026.\n".utf8),
            to: "data/categories/INSTRUCTIONS.md")
        try root.write(
            Data(CategoryLines.text(of: [topic("Pikachu"), topic("Zeus")]).utf8),
            to: PipelineConstants.uncategorizedPath)
        let hidden = (0..<10).map { number in
            CategoryControl(question: topic("Hidden\(number)"), expected: .science)
        }
        try root.write(
            Data(CategoryLines.text(of: hidden).utf8), to: PipelineConstants.categoryControlsPath)
        return root
    }

    /// Runs a command on a repository.
    ///
    /// - Parameters:
    ///   - arguments: The command and its arguments.
    ///   - root: The repository.
    /// - Throws: The command's error.
    private static func run(_ arguments: [String], root: TemporaryRoot) throws {
        var command = try PipelineTool.parseAsRoot(arguments + ["--root", root.url.path])
        try command.run()
    }

    @Test
    internal func `REQ-CAT-6 the commands write a chunk of topics, check it, and save it`() throws {
        let root = try Self.root()
        try Self.run(["categories", "--count", "1"], root: root)
        let name = try #require(CategoryChunkName("topics-1"))
        #expect(CategoryChunk.names(root: root.url) == [name])
        try Self.run(["categories", "--unanswered", "topics-1"], root: root)
        #expect(throws: PipelineError.badChunk("topics-1 has no answer parts yet.")) {
            try Self.run(["check-categories", "topics-1"], root: root)
        }
        let kinds = [
            "Pikachu": #""kind": "fiction", "series": "Pokémon""#, "Zeus": #""kind": "myth""#,
        ]
        let lines = try CategoryChunk(name: name, root: root.url).lines()
        let answers = lines.enumerated().map { index, line in
            let kind = kinds[line.question.spelling] ?? #""kind": "science""#
            return #"{"n": \#(index + 1), \#(kind)}"#
        }
        try root.write(
            Data(answers.joined(separator: "\n").utf8),
            to: "data/work/categories/topics-1.part-1.jsonl")
        try Self.run(["check-categories", "topics-1", "--date", "2026-12-21"], root: root)
        let saved = try CategoryAnswers.read(
            folder: root.url.appendingPathComponent("data/categories"), path: "data/categories")
        let pikachu = saved.topic(TopicID(spelling: "Pikachu", context: "Pikachu"))
        #expect(pikachu?.kind == .fiction)
        #expect(pikachu?.series == "Pokémon")
        #expect(saved.topic(TopicID(spelling: "Zeus", context: "Zeus"))?.kind == .myth)
        #expect(saved.topic(TopicID(spelling: "Hidden0", context: "Hidden0")) == nil)
        #expect(root.text("data/categories/log.jsonl")?.contains("2026-12-21") == true)
    }

    @Test
    internal func `REQ-PIPE-3 the category commands refuse a wrong count or chunk name`() {
        for arguments in [
            ["categories", "--count=-1"], ["categories", "--unanswered", "topics"],
            ["check-categories", "words-1"],
        ] {
            #expect(throws: (any Error).self) { try PipelineTool.parseAsRoot(arguments) }
        }
    }

    @Test
    internal func `P-CAT-3 too few lines of known kind give no chunk`() throws {
        let root = try Self.root()
        try root.write(Data(), to: PipelineConstants.categoryControlsPath)
        #expect(throws: PipelineError.self) {
            try CategoriesRunner(root: root.url).run(count: 1)
        }
        #expect(CategoryChunk.names(root: root.url).isEmpty)
    }
}
