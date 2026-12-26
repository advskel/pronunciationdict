import Testing

@testable import PronouncePipeline

/// The tests of `data/direct/` that a commit of its answers needs (REQ-GEN-12).
internal struct DirectDataTests {
    /// The repository's folder.
    private static let root = EvaluationTests.repository

    @Test(arguments: DirectList.allCases)
    internal func `REQ-GEN-12 every file of answers is the one the log says was checked`(
        list: DirectList
    ) throws {
        let answers = DirectAnswers(list: list, root: Self.root)
        let log = try answers.logLines()
        let files = answers.files()
        #expect(log.map(\.chunk).sorted() == (0..<files.count).map { answers.name(of: $0 + 1) })
        for (line, file) in zip(log.sorted { $0.chunk < $1.chunk }, files) {
            #expect(FileHash.sha256(of: file) == line.sha256, "\(line.chunk)")
            #expect(line.model == list.model, "\(line.chunk)")
        }
    }

    @Test(arguments: DirectList.allCases)
    internal func `REQ-GEN-12 each list has its instructions and enough valid hidden names`(
        list: DirectList
    ) throws {
        let folder = PipelineConstants.directFolder
        let version = try InstructionsVersion.read(
            file: list.instructionsFile, folder: folder, root: Self.root)
        #expect(version >= 8)
        let hidden = HiddenName.list(
            try DirectRunner.text("\(folder)/\(list.hiddenFile)", root: Self.root))
        #expect(hidden.count >= 100)
        for name in hidden {
            // A guide's own sound, answered, must be a close match of itself.
            let line = "\(name.question.name)|\(name.accepted[0])|||"
            #expect(name.isClose(ShortAnswer.read(line, for: name.question.name)), "\(line)")
        }
    }
}
