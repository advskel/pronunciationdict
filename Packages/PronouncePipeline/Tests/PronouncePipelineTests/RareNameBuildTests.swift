import Foundation
import PronounceKit
import PronounceStore
import Testing

@testable import PronouncePipeline

/// Tests of the missing names merged in batches (REQ-DB-7, REQ-DB-11, D-494).
internal struct RareNameBuildTests {
    /// Answers for missing names, one file each: a plain name; two that share a search key; one
    /// with a second key, one with a hyphen, and one with an accent; one with the letters of a
    /// person, one inside a longer entry, one that a name list ranks, and one that CMUdict has;
    /// Chinese, Korean, and Hungarian ones; and what is no name.
    private static let answers = [
        "Aalbek|ˈɑlbɛk|||", "Zzyrion|ˈzɪɹiən|||\nZzyrión|ˈzɪɹiən|es|Zzyrión|",
        "Müllerin|ˈmʌlɚɪn|de||", "Anna-Zzu|ˈænə ˈzu|||", "Zoubará|zuˈbɑɹə|||",
        "Karlmarx|ˈkɑɹlmɑɹks|||", "Naharis|nəˈhɑɹɪs|||", "Abbott|ˈæbət|||", "Zebra|ˈzibɹə|||",
        "Xiaofenn|ʃaʊˈfʌn|zh|晓芬|", "Hanbyeol|ˈhɑnbjʌl|ko|한별|hanbjʌl", "Zsoltika|ˈʒoʊltikə|hu||",
        "Zed/Zod|-|||", "Zqx|?|||",
    ]

    /// Entries that the names meet: a person, a longer name, and a word of CMUdict's.
    private static let overrides =
        [
            #"{"spelling": "Karl Marx", "kind": "person", "context": "Karl Marx", "prons": "#
                + #"[{"ipa": "ˈkɑɹl ˈmɑɹks", "lang": "en-US", "tags": []}]}"#,
            #"{"spelling": "Daario Naharis", "kind": "fiction", "context": "Thrones", "prons": "#
                + #"[{"ipa": "ˈdɑɹioʊ nəˈhɑɹɪs", "lang": "en-US", "tags": []}]}"#,
            #"{"spelling": "zebra", "kind": "word", "prons": "#
                + #"[{"ipa": "ˈzibɹə", "lang": "en-US", "tags": []}]}"#,
        ]
        .map { $0 + "\n" }.joined()

    /// A repository with the answers.
    ///
    /// - Returns: The repository.
    /// - Throws: An error when a file cannot be written.
    private static func root() throws -> TemporaryRoot {
        let root = try BuildFixture.root(overrides: overrides, adding: ["generated": ("", Data())])
        for (index, text) in answers.enumerated() {
            let number = String(format: "%05d", index + 1)
            try root.write(
                Data((text + "\n").utf8), to: "data/direct/missing-names/\(number).txt")
        }
        return root
    }

    /// Builds a repository's dictionary.
    ///
    /// - Parameters:
    ///   - root: The repository.
    ///   - filesPerBatch: The files of a batch, or nil for none.
    /// - Returns: The file's bytes and the report.
    /// - Throws: An error of the build.
    private static func built(_ root: TemporaryRoot, filesPerBatch: Int?) throws
        -> (dictionary: Data, report: String)
    {
        var runner = BuildRunner(root: root.url)
        runner.filesPerBatch = filesPerBatch
        _ = try runner.run()
        #expect(root.text(PipelineConstants.rareNamesPath) == nil)
        return (
            try Data(contentsOf: BuildFixture.dictionary(root)),
            try ReportCommand.text(root: root.url)
        )
    }

    @Test
    internal func `REQ-DB-7 the names give the same file in one batch, in many, and in none`()
        async throws
    {
        let root = try Self.root()
        let whole = try Self.built(root, filesPerBatch: nil)
        for count in [1, 3, 100] {
            let parted = try Self.built(root, filesPerBatch: count)
            #expect(parted.dictionary == whole.dictionary, "\(count) files a batch")
            #expect(parted.report == whole.report, "\(count) files a batch")
        }
        let reader = try DictionaryReader(url: BuildFixture.dictionary(root))
        for key in ["aalbek", "zzyrion", "muellerin", "annazzu", "zoubara", "xiaofenn", "hanbyeol"]
        {
            #expect(try await !reader.entries(forKey: key).isEmpty, "\(key)")
        }
        #expect(try await reader.entries(forKey: "karlmarx").count == 2)
        #expect(try await reader.entries(forKey: "zqx").isEmpty)
    }

    @Test
    internal func `REQ-DB-11 a name is lone when nothing else has its key or a word of it`() throws
    {
        let root = try Self.root()
        let names = try DirectNames(root: root.url)
        #expect(names.files.count == Self.answers.count)
        let taken = LoneNames.takenKeys(
            of: try [
                MergeFixture.specific(
                    "override", "Karl Marx", .person, ["ˈkɑɹl ˈmɑɹks"], context: "Karl Marx"),
                MergeFixture.specific(
                    "override", "Daario Naharis", .fiction, ["ˈdɑɹioʊ nəˈhɑɹɪs"], context: "Thrones"
                ),
                MergeFixture.word("override", "zebra", ["ˈzibɹə"]),
            ], people: [])
        let lone = try LoneNames(
            of: names,
            taken: taken,
            chinese: [],
            lists: NameLists(surnames: MergeFixture.ranked(["ABBOTT"]), givenNames: [])
        )
        let every = try names.files.flatMap { try names.answered(in: $0).map(\.name) }
        #expect(every.count == 13)
        #expect(
            every.filter(lone.contains(_:)) == ["Aalbek", "Zoubará", "Hanbyeol", "Zsoltika"])
        // The words of a well-known person of the direct calls get no entry, so they take none.
        let person = try MergeFixture.specific(
            "generated", "Ann Aalbek", .person, ["ˈæn ˈɑlbɛk"], context: "Ann Aalbek")
        #expect(LoneNames.takenKeys(of: [person], people: []).contains("aalbek"))
        #expect(
            LoneNames.takenKeys(of: [person], people: [ExactText("ann aalbek")]) == ["annaalbek"])
    }

    @Test
    internal func `REQ-DB-11 a name with the letters by which a person is found is not lone`()
        throws
    {
        let root = try TemporaryRoot()
        try root.write(
            Data("Jamblichus|dʒæmˈblɪkəs|el||\nAalbek|ˈɑlbɛk|||\n".utf8),
            to: "data/direct/missing-names/00001.txt")
        var merger = Merger(names: MergeFixture.names, wordRanks: [:])
        merger.samePeople = SamePeopleStep(
            people: try SamePeople.read(
                "name\tapp\treason\nJamblichus\tIamblichus\ttitle\n", file: "same"),
            facts: [:])
        let person = try MergeFixture.specific(
            "override", "Iamblichus", .person, ["aɪˈæmblɪkəs"], context: "Iamblichus")
        let gathering = try RareNameGathering(
            root: root.url, merger: merger, records: [person], lists: [], filesPerBatch: 1)
        let merged = try gathering.merged()
        gathering.remove()
        // Both have the key, so the name is an entry, and no row of `rare_name` has it.
        let found = merged.entries.filter { $0.keys.contains("jamblichus") }.map(\.entry.spelling)
        #expect(found.sorted() == ["Iamblichus", "Jamblichus"])
        #expect(merged.entries.count == 2)
    }

    @Test
    internal func `REQ-DB-11 a name with the letters of an article's title is not lone`() throws {
        let root = try TemporaryRoot()
        try root.write(
            Data("Johnlie|ˈdʒɑnli|||\nAalbek|ˈɑlbɛk|||\n".utf8),
            to: "data/direct/missing-names/00001.txt")
        var merger = Merger(names: MergeFixture.names, wordRanks: [:])
        merger.evidence.knownPeople = [ExactText("jon lie")]
        merger.articlesOfPeople = [ExactText("Jon Lie"): "John Lie (professor)"]
        let gathering = try RareNameGathering(
            root: root.url,
            merger: merger,
            records: [
                MergeFixture.specific(
                    "wikipedia", "Lie", .topic, ["li"], context: "John Lie (professor)"),
                MergeFixture.specific(
                    "generated", "Jon Lie", .person, ["ˌdʒɑn ˈli"], context: "Jon Lie"),
            ],
            lists: [],
            filesPerBatch: 1
        )
        let merged = try gathering.merged()
        gathering.remove()
        let found = merged.entries.filter { $0.keys.contains("johnlie") }.map(\.entry.spelling)
        // It is an entry, though the article was no person's yet when the names were parted.
        #expect(found == ["Johnlie"])
    }
}
