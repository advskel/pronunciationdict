import Foundation
import PronounceKit
import Testing

@testable import PronouncePipeline

/// Tests of `compare` as a whole, in a repository and a private folder made for each test
/// (REQ-EVAL-7, REQ-GEN-1, D-446).
@Suite(.timeLimit(.minutes(1)))
internal struct CompareRunnerTests {
    /// The run's date.
    private static let date = "2026-12-22"

    /// The first reference: one word we say another way, one phrase, and headwords we lack.
    private static let first = [
        "zam\t*zQm", "vabble\t*vAbUl", "Zorble@Bob\t*zOrbUl", "narf\t*nArf", "zam pito\t*zAm",
    ]

    /// The second reference.
    private static let second = [
        "zam\tz8m", "vabble\t^v1.b7l", "zorp\tz6rp", "zams\tz1mz", "zam-pito\tz1m.^p5.t6",
    ]

    /// The Wiktionary extract: headwords, a form, a misspelling, a suffix, and another language's.
    private static var wiktionary: String {
        [
            line("zorp", "noun", ["countable"]), line("Quix", "name", []),
            line("blarg", "noun", ["form-of", "plural"]), line("vibbo", "noun", ["misspelling"]),
            line("vabble", "verb", ["transitive"]), line("Zorble", "name", []),
            line("zorble", "noun", ["form-of"]), line("narf", "suffix", []),
            line("vibbo", "noun", ["alt-of"]),
            line("zams", "noun", []), line("grundel", "noun", []),
            line("MP2", "noun", []), line("pfft", "intj", []), line("zorp", "verb", ["alt-of"]),
            line("zam pito", "noun", []), line("MLB", "name", ["alt-of", "initialism"]),
        ]
        .joined(separator: "\n") + "\n"
            + #"{"senses": [{}], "pos": "noun", "word": "narf", "lang": "Dutch", "#
            + #""lang_code": "nl"}"# + "\n"
    }

    /// The repository.
    private let root: TemporaryRoot

    /// The private folder.
    private let folder: TemporaryRoot

    /// Makes both, with every input `compare` reads.
    ///
    /// - Throws: An error when a file cannot be made.
    internal init() throws {
        root = try TemporaryRoot()
        folder = try TemporaryRoot()
        for (name, text) in [
            ("one.table.tsv", CompareFixture.firstTable),
            ("two.table.tsv", CompareFixture.secondTable),
            ("first.txt", Self.first.joined(separator: "\n") + "\n"),
            ("second.txt", "# a comment\n" + Self.second.joined(separator: "\n") + "\n"),
        ] {
            try folder.write(Data(text.utf8), to: name)
        }
        try CompareFixture.write(
            [
                (try CompareFixture.entry("zam", .word, ["zæm"]), 90),
                (try CompareFixture.entry("pito", .word, ["ˈpitoʊ"]), 50),
                (try CompareFixture.entry("grundle", .word, ["ˈɡɹʌndəl"]), 90),
            ],
            to: root.url.appendingPathComponent(PipelineConstants.dictionaryPath)
        )
        let buckets = [
            ["zam"], ["zorp", "quix"], ["blarg", "vibbo", "grundel", "mp2", "pfft", "mlb"],
        ]
        let words = TestFiles.gzip(TestFiles.wordfreq(buckets), name: nil)
        let extract = TestFiles.gzip(Data(Self.wiktionary.utf8), name: nil)
        try root.write(words, to: "data/raw/word_frequency/words.gz")
        try root.write(extract, to: "data/raw/wiktionary/extract.gz")
        try root.writeManifest([
            "word_frequency": ("words.gz", words), "wiktionary": ("extract.gz", extract),
        ])
        try git(["init", "--quiet"])
        try git(["add", "data/sources.json"])
    }

    /// A line of the extract, as it writes an English entry.
    ///
    /// - Parameters:
    ///   - word: The headword.
    ///   - part: The part of speech.
    ///   - tags: The tags of its one sense.
    /// - Returns: The line.
    private static func line(_ word: String, _ part: String, _ tags: [String]) -> String {
        let list = tags.map { "\"\($0)\"" }.joined(separator: ", ")
        return #"{"senses": [{"tags": [\#(list)]}], "pos": "\#(part)", "word": "\#(word)", "#
            + #""lang": "English", "lang_code": "en"}"#
    }

    /// Runs git in the repository.
    ///
    /// - Parameter arguments: The arguments after `git`.
    /// - Throws: An error when git cannot be started.
    private func git(_ arguments: [String]) throws {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/env")
        process.arguments = ["git", "-C", root.url.path] + arguments
        try process.run()
        process.waitUntilExit()
    }

    /// The runner.
    ///
    /// - Parameter reference: The private folder, by default the test's.
    /// - Returns: The runner.
    private func runner(reference: URL? = nil) -> CompareRunner {
        CompareRunner(root: root.url, reference: reference ?? folder.url, date: Self.date)
    }

    @Test
    internal func `D-446 the missing headwords are listed in REQ-GEN-1's order`() async throws {
        _ = try await runner().run(saves: false)
        // An initialism and a spelling with a digit are headwords (D-461).
        // blarg is only a form, vibbo a misspelling and another spelling, narf a suffix; the
        // lookup builds zams from zam, and zam pito from its two words; it corrects grundel to
        // grundle, which would take a rare word for another, so grundel is asked; pfft is a sound.
        #expect(
            folder.text(PipelineConstants.headwordsFile)
                == """
                spelling\tkind\tgroup
                zorp\tword\tfrequency
                Quix\tname\tfrequency
                grundel\tword\tfrequency
                MP2\tword\tfrequency
                MLB\tname\tfrequency
                vabble\tword\tboth
                Zorble\tname\tfirst

                """)
    }

    @Test
    internal func `REQ-EVAL-7 compare prints totals and keeps words in the private folder`()
        async throws
    {
        let printed = try await runner().run(saves: true).joined(separator: "\n")
        let path = "\(PipelineConstants.evaluationResultsFolder)/\(Self.date)/reference.md"
        let report = try #require(root.text(path))
        #expect(printed.hasPrefix(report))
        #expect(report.contains("5 headwords: 1 compared, 4 without an entry of ours"))
        #expect(report.contains("| All | 1 | 0.0% | 100.0% | 0.0% | 0.0% |"))
        #expect(report.contains("| Both differ from every sound we show | 1 | 1 |"))
        #expect(report.contains("| All | 7 | 1 | 1 | 1 |"))
        for word in ["zam", "vabble", "zorp", "zum"] {
            #expect(!printed.contains(word))
        }
        let words = try #require(folder.text(PipelineConstants.bothDifferFile))
        #expect(words.hasSuffix("references agree\nzam\t90\tzæm\tzum\tzum\tyes\n"))
        for name in [PipelineConstants.bothDifferFile, PipelineConstants.headwordsFile] {
            let attributes = try FileManager.default.attributesOfItem(
                atPath: folder.url.appendingPathComponent(name).path)
            #expect(attributes[.posixPermissions] as? Int == PipelineConstants.privateFileMode)
        }
        #expect(printed.contains("No line of a reference stands in the 1 tracked files."))
    }

    @Test
    internal func `REQ-EVAL-7 a folder inside a repository is refused`() async throws {
        let inside = root.url.appendingPathComponent("data/private")
        try FileManager.default.createDirectory(at: inside, withIntermediateDirectories: true)
        let link = folder.url.appendingPathComponent("link")
        try FileManager.default.createSymbolicLink(at: link, withDestinationURL: inside)
        let missing = folder.url.appendingPathComponent("missing")
        for url in [root.url, inside, link, missing] {
            await #expect(throws: PipelineError.self) {
                try await runner(reference: url).run(saves: false)
            }
        }
        // Another repository, or a worktree of this one, is no place for them either.
        try folder.write(Data("gitdir: elsewhere".utf8), to: ".git")
        await #expect(throws: PipelineError.self) { try await runner().run(saves: false) }
    }

    @Test
    internal func `REQ-EVAL-7 a line of a reference in a tracked file fails the run`()
        async throws
    {
        // Not tracked yet, the file is no leak.
        try root.write(Data("1\tzorp\tz6rp\tx\nzorp z6rp\n".utf8), to: "data/leak.tsv")
        _ = try await runner().run(saves: false)
        try git(["add", "data/leak.tsv"])
        await #expect(
            throws: PipelineError.referenceRefused(
                "Tracked files hold lines of a private reference: data/leak.tsv (1) (REQ-EVAL-7).")
        ) {
            try await runner().run(saves: false)
        }
    }

    @Test
    internal func `REQ-PIPE-3 a missing table, reference, or repository is an error`()
        async throws
    {
        try folder.write(Data(CompareFixture.firstTable.utf8), to: "two.table.tsv")
        await #expect(throws: PipelineError.self) { try await runner().run(saves: false) }
        try FileManager.default.removeItem(at: folder.url.appendingPathComponent("two.table.tsv"))
        await #expect(throws: PipelineError.self) { try await runner().run(saves: false) }
        try folder.write(Data(CompareFixture.secondTable.utf8), to: "two.table.tsv")
        try folder.write(Data([0xFF, 0xFE]), to: "second.txt")
        await #expect(throws: PipelineError.self) { try await runner().run(saves: false) }
        #expect(throws: PipelineError.self) { try RepositoryLeaks.find([], in: folder.url) }
    }

    @Test
    internal func `REQ-EVAL-7 compare needs a reference folder`() throws {
        #expect(throws: (any Error).self) { try CompareCommand.parse([]) }
        let command = try CompareCommand.parse(["--reference", "x", "--save"])
        #expect(command.reference == "x" && command.save)
    }
}
