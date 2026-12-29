import Testing

@testable import PronouncePipeline

/// The tests of `data/direct/` that a commit of its answers needs (REQ-GEN-12).
internal struct DirectDataTests {
    /// The repository's folder.
    private static let root = EvaluationTests.repository

    /// The most files of a list that a test reads line by line (R8-23).
    ///
    /// All of them are read while there are no more, and otherwise this many, spread evenly, the
    /// last always among them. M35 will bring millions of lines, which the build reads on every
    /// core.
    private static let mostFilesRead = 100

    /// Which of a list's files to read.
    ///
    /// - Parameters:
    ///   - count: The number of files.
    ///   - most: The most to read.
    /// - Returns: The places, from 0, in order: all of them for `count <= most`, else `most`
    ///   places from the first file to the last, as evenly as they go.
    private static func spread(count: Int, most: Int) -> [Int] {
        guard count > most, most > 1 else {
            return Array(0..<min(count, most))
        }
        return (0..<most).map { $0 * (count - 1) / (most - 1) }
    }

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

    @Test
    internal func `REQ-GEN-12 the files read are all, or a hundred spread evenly`() {
        #expect(Self.spread(count: 0, most: 100).isEmpty)
        #expect(Self.spread(count: 100, most: 100) == Array(0..<100))
        let places = Self.spread(count: 101, most: 100)
        #expect(places.count == 100 && places.first == 0 && places.last == 100)
        #expect(Set(places).count == 100 && places == places.sorted())
        let many = Self.spread(count: 11_000, most: 100)
        #expect(many.count == 100 && many.last == 10_999 && Set(many).count == 100)
        #expect(zip(many, many.dropFirst()).allSatisfy { 105...115 ~= $1 - $0 })
    }

    @Test(arguments: DirectList.allCases)
    internal func `REQ-GEN-12 every line of the files read passes the checks of the build`(
        list: DirectList
    ) throws {
        let answers = DirectAnswers(list: list, root: Self.root)
        let files = answers.files()
        var records = 0
        for place in Self.spread(count: files.count, most: Self.mostFilesRead) {
            // The build's own read: it throws for a line that no check would accept.
            records += try answers.records(of: files[place]).count
        }
        #expect(records > 0)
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
