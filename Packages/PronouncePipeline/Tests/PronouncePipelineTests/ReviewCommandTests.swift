import Foundation
import Testing

@testable import PronouncePipeline

/// Tests of the commands `review` and `check-review` (REQ-REV-2, REQ-REV-3, REQ-PIPE-3).
internal struct ReviewCommandTests {
    /// A question with two sounds.
    ///
    /// - Parameter word: The word.
    /// - Returns: The question.
    private static func question(_ word: String) -> SenseQuestion {
        SenseQuestion(
            spelling: word,
            sounds: [
                SenseQuestionSound(ipa: "lid", lang: nil, tags: [], usages: []),
                SenseQuestionSound(ipa: "lɛd", lang: nil, tags: [], usages: []),
            ],
            popularity: 1
        )
    }

    /// A repository with the instructions, two words to ask, and ten hidden ones.
    ///
    /// - Returns: The repository.
    /// - Throws: An error when a file cannot be written.
    private static func root() throws -> TemporaryRoot {
        let root = try TemporaryRoot()
        try root.write(
            Data("# I\n\nVersion 3, December 22, 2026.\n".utf8), to: "data/review/INSTRUCTIONS.md")
        try root.write(
            Data(
                CategoryLines.text(
                    of: [question("lead"), question("bow")].map(SenseControl.init(asking:))
                ).utf8),
            to: PipelineConstants.sensesPath)
        let meanings = [
            SenseControl.Meaning(sounds: [1], parts: []),
            SenseControl.Meaning(sounds: [2], parts: []),
        ]
        let hidden = (0..<5).flatMap { number in
            [
                SenseControl(
                    question: question("split\(number)"), isHidden: true, expected: meanings),
                SenseControl(question: question("whole\(number)"), isHidden: true, expected: []),
            ]
        }
        try root.write(
            Data(CategoryLines.text(of: hidden).utf8), to: PipelineConstants.senseControlsPath)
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
    internal func `REQ-REV-3 the commands write a chunk, check it, and save it`() throws {
        let root = try Self.root()
        try Self.run(["review", "senses", "--count", "3"], root: root)
        let name = try #require(ReviewChunkName("senses-1"))
        #expect(ReviewChunkName.waiting(root: root.url) == [name])
        try Self.run(["review", "senses", "--unanswered", "senses-1"], root: root)
        // What waits is not asked again.
        try Self.run(["review", "senses", "--count", "1"], root: root)
        #expect(ReviewChunkName.waiting(root: root.url).count == 1)
        #expect(throws: PipelineError.badChunk("senses-1 has no answer parts yet.")) {
            try Self.run(["check-review", "senses-1"], root: root)
        }
        let lines = try ReviewChunk<SenseControl>(name: name, root: root.url).lines()
        #expect(lines.count == 12)
        let split = #"[{"sounds": [2], "as": ["noun"]}, {"sounds": [1], "as": ["verb"]}]"#
        let answers = lines.enumerated().map { index, line in
            let groups = line.isHidden && line.expected.isEmpty ? "[]" : split
            return #"{"n": \#(index + 1), "groups": \#(groups)}"#
        }
        let part = "data/work/review/senses-1.part-1.jsonl"
        // Every word split: the whole ones are wrong, and the chunk is rejected.
        let wrong = lines.indices.map { #"{"n": \#($0 + 1), "groups": \#(split)}"# }
        try root.write(Data(wrong.joined(separator: "\n").utf8), to: part)
        #expect(throws: PipelineError.self) {
            try Self.run(["check-review", "senses-1"], root: root)
        }
        #expect(root.text(part) == nil)
        try root.write(Data(answers.joined(separator: "\n").utf8), to: part)
        try Self.run(["check-review", "senses-1", "--date", "2026-12-22"], root: root)
        let saved = try SenseAnswers.read(
            folder: root.url.appendingPathComponent("data/review"), path: "data/review")
        #expect(
            saved.answer(for: "lead")?.groups.map { $0.sounds.map(\.ipa) } == [["lɛd"], ["lid"]])
        #expect(saved.answer(for: "split0") == nil)
        let log = try #require(root.text("data/review/log.jsonl"))
        #expect(log.contains(#""instructions":3"#) && log.contains("Claude Opus 5.6"))
        #expect(ReviewChunkName.waiting(root: root.url).isEmpty)
        #expect(throws: PipelineError.badChunk("senses-1 is already accepted.")) {
            try Self.run(["check-review", "senses-1"], root: root)
        }
    }

    @Test
    internal func `REQ-PIPE-3 the review commands refuse a wrong list, count, or name`() {
        for arguments in [
            ["review", "words"], ["review", "senses", "--count=-1"],
            ["review", "senses", "--unanswered", "senses"], ["check-review", "topics-1"],
        ] {
            #expect(throws: (any Error).self) { try PipelineTool.parseAsRoot(arguments) }
        }
    }

    @Test
    internal func `P-REV-3 too few lines whose answer is certain give no chunk`() throws {
        let root = try Self.root()
        try root.write(Data(), to: PipelineConstants.senseControlsPath)
        #expect(throws: PipelineError.self) {
            try ReviewRunner<SenseControl>(root: root.url, list: .wordSenses).run(count: 1)
        }
    }
}
