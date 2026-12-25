import Foundation
import PronounceKit
import Testing

@testable import PronouncePipeline

/// Tests of the commands `review` and `check-review` on the lists `say` and `looks` (REQ-REV-7,
/// REQ-REV-10, REQ-REV-14).
internal struct SpellingReviewCommandTests {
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

    /// A line of `say` about a made-up word.
    ///
    /// - Parameters:
    ///   - spelling: The word.
    ///   - isHidden: Whether it is hidden.
    /// - Returns: The line.
    /// - Throws: `EntryError`.
    private static func line(_ spelling: String, isHidden: Bool = false) throws -> SayLine {
        let entry = try SpellingReviewFixture.entry(spelling, .word, [("ˈlɛtəs", ["cmudict"])])
        return SayLine(
            question: SpellingReviewFixture.spelling([entry]).question,
            expected: isHidden ? HiddenAnswer(sort: .settled, settled: "ˈlɛtəs") : nil
        )
    }

    /// A repository with lines of `say` and its instructions.
    ///
    /// - Returns: The repository.
    /// - Throws: An error when a file cannot be written.
    private static func root() throws -> TemporaryRoot {
        let root = try TemporaryRoot()
        try root.write(
            Data("Version 1, December 22, 2026.".utf8), to: "data/review/INSTRUCTIONS-say.md")
        let asked = try ["alpha", "beta", "gamma"].map { try line($0) }
        try root.write(
            Data(CategoryLines.text(of: asked).utf8), to: ReviewList.say.questionsPath)
        let hidden = try (0..<20).map { try line("hidden\($0)", isHidden: true) }
        try root.write(
            Data(CategoryLines.text(of: hidden).utf8), to: ReviewList.say.controlsPath)
        return root
    }

    @Test
    internal func `REQ-REV-14 a chunk of say saves what differs, and what it covered`() throws {
        let root = try Self.root()
        try Self.run(["review", "say", "--count", "1", "--lines", "2"], root: root)
        let name = try #require(ReviewChunkName("say-1"))
        let lines = try ReviewChunk<SayLine>(name: name, root: root.url).lines()
        #expect(lines.count == 22)
        #expect(lines.first?.isShown == false)
        let answers = lines.enumerated().map { index, line in
            let ipa = line.subject == "beta" ? "ˈbeɪtə" : "ˈlɛtəs"
            return #"{"n": \#(index + 1), "ipa": "\#(ipa)"}"#
        }
        try root.write(
            Data(answers.joined(separator: "\n").utf8), to: "data/work/review/say-1.part-1.jsonl")
        try Self.run(["check-review", "say-1"], root: root)
        let folder = root.url.appendingPathComponent("data/review")
        let saved = try SpellingAnswers.read(folder: folder, path: "data/review")
        #expect(saved.fingerprints.count == 2)
        let text = try #require(root.text("data/review/say-1.jsonl"))
        #expect(text.split(separator: "\n").count == 1 && text.contains("ˈbeɪtə"))
        #expect(root.text("data/review/log.jsonl")?.contains(#""effort":"low""#) == true)
        // What it covered is not asked again, though no build has run since.
        try Self.run(["review", "say", "--count", "5", "--shown"], root: root)
        let second = try #require(ReviewChunkName("say-2"))
        let next = try ReviewChunk<SayLine>(name: second, root: root.url).lines()
        #expect(next.filter { !$0.isHidden }.map(\.subject) == ["gamma"])
        #expect(next.filter(\.isShown).count == next.count)
        #expect(ReviewChunkName.waiting(root: root.url) == [second])
        // Nor what waits, whichever way it is asked.
        try Self.run(["review", "say", "--count", "1"], root: root)
        #expect(ReviewChunkName.waiting(root: root.url) == [second])
    }

    @Test
    internal func `REQ-REV-11 a spelling the chunk asks about is not hidden in it too`() throws {
        let root = try Self.root()
        // Only 20 lines can be hidden, as many as a chunk needs, and one is of an asked spelling.
        let controls = try (["alpha"] + (1..<20).map { "hidden\($0)" })
            .map { try Self.line($0, isHidden: true) }
        try root.write(
            Data(CategoryLines.text(of: controls).utf8), to: ReviewList.say.controlsPath)
        #expect(throws: PipelineError.self) {
            try Self.run(["review", "say", "--count", "1", "--lines", "1"], root: root)
        }
        let more = controls + [try Self.line("hidden20", isHidden: true)]
        try root.write(Data(CategoryLines.text(of: more).utf8), to: ReviewList.say.controlsPath)
        try Self.run(["review", "say", "--count", "1", "--lines", "1"], root: root)
        let name = try #require(ReviewChunkName("say-1"))
        let lines = try ReviewChunk<SayLine>(name: name, root: root.url).lines()
        #expect(lines.filter { $0.subject == "alpha" }.map(\.isHidden) == [false])
    }

    @Test(arguments: ReviewList.allCases)
    internal func `P-REV-1 D-483 a chunk is logged at an effort its list may have and no other`(
        _ list: ReviewList
    ) throws {
        let isMedium = [ReviewList.wordSenses, .search, .sounds, .natives].contains(list)
        #expect(PipelineConstants.reviewEffort(for: list) == (isMedium ? "medium" : "low"))
        let name = "\(list.rawValue)-1"
        for effort in ["low", "medium", "max"] {
            let arguments = [name, "--effort", effort]
            if effort == (isMedium ? "medium" : "low") || (list == .say && effort == "medium") {
                #expect(try CheckReviewCommand.parse(arguments).effort == effort)
            } else {
                #expect(throws: (any Error).self) { try CheckReviewCommand.parse(arguments) }
            }
        }
        #expect(try CheckReviewCommand.parse([name]).effort == nil)
    }

    @Test
    internal func `REQ-REV-5 a chunk without its list of covered lines is refused`() throws {
        let root = try Self.root()
        try root.write(Data(), to: "data/review/say-1.jsonl")
        #expect(throws: PipelineError.missingInput("data/review/say-1.seen")) {
            try SpellingAnswers.read(
                folder: root.url.appendingPathComponent("data/review"), path: "data/review")
        }
    }

    @Test
    internal func `REQ-REV-10 accepted looks are read by the build`() throws {
        let root = try TemporaryRoot()
        let kept = [
            LookAnswer(identity: "a1", list: "order", spelling: "koch", isAgreed: true),
            LookAnswer(identity: "b2", list: "say", spelling: "amor", isAgreed: false),
        ]
        try root.write(
            Data(CategoryLines.text(of: kept).utf8), to: "data/review/looks-1.jsonl")
        let folder = root.url.appendingPathComponent("data/review")
        let inputs = try ReviewInputs.read(folder: folder, path: "data/review")
        #expect(inputs.looks.identities == ["a1", "b2"])
        #expect(try ReviewList.looks.answeredFingerprints(in: folder) == ["a1", "b2"])
        #expect(try ReviewList.wordSenses.answeredFingerprints(in: folder).isEmpty)
    }

    @Test
    internal func `REQ-REV-13 the definitions are read, and may be missing`() throws {
        let root = try TemporaryRoot()
        let path = PipelineConstants.definitionsPath
        let file = root.url.appendingPathComponent(path)
        #expect(try WordDefinitions.read(file, path: path).text(for: "row").isEmpty)
        try root.write(
            Data(#"{"spelling":"row","definitions":[{"part":"noun","gloss":"A line"}]}"#.utf8),
            to: path)
        #expect(try WordDefinitions.read(file, path: path).text(for: "row") == "noun: A line")
    }
}
