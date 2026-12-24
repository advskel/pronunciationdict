import Foundation
import PronounceKit
import Testing

@testable import PronouncePipeline

/// Tests of the list `headwords` of `gaps` (REQ-GEN-1, REQ-GEN-2, REQ-GEN-4, REQ-GEN-6, P-GEN-5,
/// D-446).
@Suite(.timeLimit(.minutes(2)))
internal struct HeadwordGapsTests {
    /// The file's header.
    private static let header = "spelling\tkind\tgroup\n"

    /// A run on a small repository with a file of headwords beside it.
    ///
    /// - Parameters:
    ///   - text: The file's text.
    ///   - accepted: The accepted chunks' text, by name.
    /// - Returns: The repository, and what the run printed.
    /// - Throws: An error when a file cannot be written or the run fails.
    private static func run(_ text: String, accepted: [String: String] = [:]) async throws
        -> (root: TemporaryRoot, printed: [String])
    {
        let root = try GapsRunnerRunTests.root(words: [], places: [])
        let outside = try TemporaryRoot()
        try outside.write(Data(text.utf8), to: "headwords.tsv")
        for (name, records) in accepted {
            try root.write(Data(records.utf8), to: "data/generated/\(name).jsonl")
        }
        let printed = try await GapsRunnerRunTests.run(
            root, count: 20, headwords: outside.url.appendingPathComponent("headwords.tsv"))
        return (root, printed)
    }

    @Test
    internal func `D-446 headwords come last, in the file's order, but those known or answered`()
        async throws
    {
        let rows = [
            "HDMI\tword\tfrequency", "Zorbeck\tname\tfrequency", "zufkin\tword\tboth",
            // The dictionary has the first, step 3 builds the second, and it has both words of
            // the third and one of the fourth.
            "walk\tword\tboth", "walks\tword\tboth", "Worcester walk\tword\tfirst",
            "zorbine walk\tword\tfirst",
            // In capitals it is no past tense of *walk* (D-461).
            "WALKED\tword\tfrequency",
            // An accepted chunk of another list, and a waiting one, answer these (REQ-GEN-6).
            "Kaur\tname\tsecond", "CeraVe\tname\tsecond", "zufkin\tword\tsecond",
        ]
        let kaur = #"{"spelling": "Kaur", "kind": "name", "prons": [{"ipa": "kɔɹ"}]}"#
        let (root, printed) = try await Self.run(
            Self.header + rows.joined(separator: "\n") + "\n",
            accepted: ["surnames-4": kaur + "\n"])
        #expect(GapsRunnerRunTests.written(printed).last == "headwords-1")
        #expect(printed.last == "No gaps are left in the lists of P-GEN-5.")
        let chunk = PendingChunk(name: ChunkName(list: .headwords, number: 1), root: root.url)
        let canaries = try chunk.canaries().map(\.line)
        #expect(canaries.count == PipelineConstants.canariesPerChunk)
        #expect(
            try chunk.lines().filter { !canaries.contains($0) }.map(\.text) == [
                "HDMI", "Zorbeck", "zufkin", "zorbine walk", "WALKED",
            ])
    }

    @Test
    internal func `REQ-GEN-2 a chunk of headwords has name canaries by its share of names`()
        throws
    {
        let list = try HeadwordList(
            text: Self.header + "Aa\tname\tboth\nbb\tword\tboth\nCc\tname\tfirst\n", file: "h")
        #expect(list.lines.map(\.spelling) == ["Aa", "bb", "Cc"])
        let (name, word) = (list.lines[0], list.lines[1])
        let counts = [[name], [word], [name, word, word], [name, name, word], []]
            .map(list.nameCanaries(among:))
        #expect(counts == [5, 0, 2, 3, 0])
        let canary = { (spelling: String) in
            Canary(line: GapLine(spelling: spelling), accepted: ["ə"])
        }
        let words = (0..<20).map { canary("w\($0)") }
        let names = (0..<20).map { canary("N\($0)") }
        for count in 0...PipelineConstants.canariesPerChunk {
            let picked = try GapsRunner.canaries(
                for: ChunkName(list: .headwords, number: 1),
                lines: [name],
                from: CanaryPools(all: words, first: names, firstCount: count)
            )
            #expect(picked.count(where: names.contains) == count)
            #expect(picked.count == PipelineConstants.canariesPerChunk)
        }
        #expect(GapList.headwords.kind == .word)
        #expect(GapList.headwords.firstCanaryKinds == [.name])
    }

    @Test
    internal func `REQ-GEN-4 a chunk of headwords is accepted as any other`() async throws {
        let (root, _) = try await Self.run(Self.header + "zufkin\tword\tboth\n")
        let name = ChunkName(list: .headwords, number: 1)
        let chunk = PendingChunk(name: name, root: root.url)
        let sounds = Dictionary(
            uniqueKeysWithValues: try chunk.canaries().map { ($0.line.spelling, $0.accepted[0]) })
        let answers = try chunk.lines().map { line in
            let ipa = sounds[line.spelling] ?? "ˈzʌfkɪn"
            return #"{"spelling": "\#(line.spelling)", "kind": "word", "prons": "#
                + #"[{"ipa": "\#(ipa)"}]}"# + "\n"
        }
        try root.write(
            Data(answers.joined().utf8), to: "data/work/gaps/headwords-1.part-1.jsonl")
        let printed = try CheckGeneratedRunner(root: root.url).run(name, date: "2026-12-22")
        #expect(printed.first?.hasPrefix("headwords-1 accepted") == true)
        let accepted = try AcceptedChunks.read(root: root.url)
        #expect(accepted.records.map(\.spelling) == ["zufkin"])
        #expect(accepted.keys(answeredOnlyBy: .headwords) == ["zufkin"])
    }

    @Test
    internal func `D-446 a file that is missing or not in its format is refused`() throws {
        for text in [
            "", "zufkin\tword\tboth\n", Self.header + "zufkin\tword\n",
            Self.header + "zufkin\tplace\tboth\n", Self.header + "zufkin\tword\tthird\n",
            Self.header + "\tword\tboth\n", Self.header + "zuf | kin\tword\tboth\n",
        ] {
            #expect(throws: PipelineError.self, "\(text)") {
                try HeadwordList(text: text, file: "h")
            }
        }
        let missing = FileManager.default.temporaryDirectory.appendingPathComponent(
            "no-\(UUID().uuidString).tsv")
        #expect(throws: PipelineError.missingInput(missing.path)) {
            try HeadwordList(url: missing)
        }
    }

    @Test
    internal func `REQ-GEN-4 a headword may be a god, and a place needs its context`() {
        #expect(GapList.headwords.answerKinds(hasContext: false) == [.word, .name, .myth])
        #expect(GapList.fictionalNames.answerKinds(hasContext: true) == [.fiction])
        #expect(GapList.headwords.answerKinds(hasContext: true) == [.place])
    }
}
