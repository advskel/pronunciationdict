import Foundation
import PronounceKit
import Testing

@testable import PronouncePipeline

/// Tests of the override list's evidence file (D-182).
internal struct OverrideEvidenceTests {
    /// The repository's folder, found from this file's place in it.
    private static let repository = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent()
        .deletingLastPathComponent()
        .deletingLastPathComponent()
        .deletingLastPathComponent()
        .deletingLastPathComponent()

    /// Two lines of an override list.
    private static let list = """
        {"spelling": "Quincy", "kind": "place", "context": "Quincy, Massachusetts", \
        "prons": [{"ipa": "ˈkwɪnzi", "lang": "en-US", "label": "local", "tags": []}]}
        {"spelling": "the", "kind": "word", "prons": [{"ipa": "ðə", "lang": "en-US", "tags": []}, \
        {"ipa": "ði", "lang": "en-US", "tags": []}]}
        """

    /// The header of the evidence file.
    private static let header = PipelineConstants.overrideEvidenceColumns.joined(separator: "\t")

    /// The row of the line *Quincy*.
    private static let quincy = [
        "Quincy", "place", "Quincy, Massachusetts", "ˈkwɪnzi", "Merriam-Webster",
        "https://www.merriam-webster.com/dictionary/Quincy", "ˈkwin-zē", "MassDOT",
        "https://www.mass.gov/guide.pdf", "Quincy QUIN-ZEE", "2026-12-16", "",
    ]

    /// The row of the line *the*.
    private static let the = [
        "the", "word", "", "ðə, ði", "Merriam-Webster",
        "https://www.merriam-webster.com/dictionary/the", "t͟hə; t͟hē", "Wikipedia",
        "https://en.wikipedia.org/wiki/The", "/ðə/, /ði/", "2026-12-16", "a note",
    ]

    /// The list's records.
    ///
    /// - Returns: Its two records.
    /// - Throws: An error for an invalid line, which would be a mistake in this test.
    private static func records() throws -> [Record] {
        try RecordFileReader.records(from: list, file: "list", isFromOverrideList: true)
    }

    /// An evidence file of these rows, after the header.
    ///
    /// - Parameter rows: The rows' columns.
    /// - Returns: The file's text.
    private static func evidence(_ rows: [[String]]) -> String {
        ([header] + rows.map { $0.joined(separator: "\t") }).joined(separator: "\n") + "\n"
    }

    @Test
    internal func `D-182 every override line has its row of two sources, and every row its line`()
        throws
    {
        let problems = try OverrideEvidence.problems(root: Self.repository)
        #expect(problems.isEmpty, "\(problems)")
    }

    @Test
    internal func `D-182 a list and its evidence that agree have no problem`() throws {
        let problems = OverrideEvidence.problems(
            records: try Self.records(), evidence: Self.evidence([Self.the, Self.quincy]))
        #expect(problems.isEmpty)
    }

    @Test
    internal func `D-182 a line without a row and a row without a line are both found`() throws {
        var other = Self.quincy
        other[0] = "Woburn"
        other[2] = "Woburn, Massachusetts"
        let problems = OverrideEvidence.problems(
            records: try Self.records(), evidence: Self.evidence([Self.the, other]))
        #expect(
            problems == [
                .missingRow("Quincy | place | Quincy, Massachusetts"),
                .missingLine("Woburn | place | Woburn, Massachusetts"),
            ])
    }

    @Test
    internal func `D-182 a pronunciation changed without a new check fails`() throws {
        var changed = Self.the
        changed[3] = "ði, ðə"
        let problems = OverrideEvidence.problems(
            records: try Self.records(), evidence: Self.evidence([changed, Self.quincy]))
        #expect(problems == [.pronunciations("the | word | ")])
    }

    @Test
    internal func `D-182 weak sources fail: one twice, two wikis, no link, no quote, no date`() {
        var twice = Self.quincy
        twice[7] = twice[4]
        var wikis = Self.the
        wikis[4] = "Wiktionary"
        var plainLink = Self.quincy
        plainLink[5] = "http://example.org"
        var unquoted = Self.quincy
        unquoted[9] = ""
        var undated = Self.quincy
        undated[10] = "December 16"
        for (row, line) in [
            (twice, "Quincy | place | Quincy, Massachusetts"), (wikis, "the | word | "),
            (plainLink, "Quincy | place | Quincy, Massachusetts"),
            (unquoted, "Quincy | place | Quincy, Massachusetts"),
            (undated, "Quincy | place | Quincy, Massachusetts"),
        ] {
            let problems = OverrideEvidence.problems(
                records: [], evidence: Self.evidence([row]))
            #expect(problems.first == .sources(line), "\(row)")
        }
    }

    @Test
    internal func `REQ-MRG-10 a date checked that is not a real YYYY-MM-DD date fails`() {
        for text in ["2026-02-30", "2026-12-16x", "26-12-16", "2026-12-1"] {
            var row = Self.quincy
            row[10] = text
            let problems = OverrideEvidence.problems(records: [], evidence: Self.evidence([row]))
            #expect(problems.first == .sources("Quincy | place | Quincy, Massachusetts"), "\(text)")
        }
        var leap = Self.quincy
        leap[10] = "2024-02-29"
        let problems = OverrideEvidence.problems(records: [], evidence: Self.evidence([leap]))
        #expect(!problems.contains(.sources("Quincy | place | Quincy, Massachusetts")))
    }

    @Test
    internal func `D-182 a wrong header, a short row, and a repeated row fail`() throws {
        let records = try Self.records()
        #expect(
            OverrideEvidence.problems(records: records, evidence: "spelling\tkind\n")
                == [.header])
        let short = OverrideEvidence.problems(
            records: [], evidence: Self.evidence([Array(Self.quincy.dropLast())]))
        #expect(short == [.columns(row: 1)])
        let repeated = OverrideEvidence.problems(
            records: records, evidence: Self.evidence([Self.the, Self.quincy, Self.quincy]))
        #expect(repeated == [.repeatedRow("Quincy | place | Quincy, Massachusetts")])
        #expect(OverrideEvidence.Problem.header.description.hasPrefix("the header"))
        #expect(OverrideEvidence.Problem.columns(row: 2).description.contains("row 2"))
    }

    @Test
    internal func `D-182 a missing evidence file fails plainly`() throws {
        let root = try TemporaryRoot()
        let data = root.url.appendingPathComponent("data")
        try FileManager.default.createDirectory(at: data, withIntermediateDirectories: true)
        try Data(Self.list.utf8).write(
            to: root.url.appendingPathComponent(PipelineConstants.overridesPath))
        #expect(throws: PipelineError.missingInput(PipelineConstants.overrideEvidencePath)) {
            try OverrideEvidence.problems(root: root.url)
        }
    }
}
