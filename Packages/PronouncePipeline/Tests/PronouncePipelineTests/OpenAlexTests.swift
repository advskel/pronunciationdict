import Foundation
import Testing

@testable import PronouncePipeline

/// Tests of the counts of OpenAlex's names (D-494, D-496, REQ-SRC-5).
internal struct OpenAlexTests {
    /// The address of the test's one file of authors.
    private static let part = "https://openalex.s3.amazonaws.com/data/jsonl/authors/p.gz"

    /// A line of the author files.
    ///
    /// - Parameters:
    ///   - name: The name, as JSON.
    ///   - countries: The countries of the institutions.
    /// - Returns: The line.
    private static func line(_ name: String, _ countries: [String]) -> String {
        let places = countries.map { code in
            #"{"institution":{"display_name":"X","country_code":"\#(code)"},"years":[2020]}"#
        }
        return #"{"id":"https://openalex.org/A5","display_name":"\#(name)","#
            + #""display_name_alternatives":["Other Name"],"orcid":"https://orcid.org/0","#
            + #""affiliations":[\#(places.joined(separator: ","))],"#
            + #""last_known_institutions":[{"display_name":"Y","country_code":"ZZ"}]}"#
    }

    @Test
    internal func `D-496 a line gives the name and the countries of the institutions, no more`() {
        let author = OpenAlexAuthor(
            line: Data(Self.line(#"Jos\u00e9 \"Pepe\" Verdezoto"#, ["EC", "US", "EC"]).utf8))
        #expect(author?.name == #"José "Pepe" Verdezoto"#)
        #expect(author?.countries == ["EC", "US"])
        #expect(OpenAlexAuthor(line: Data(#"{"id":"x"}"#.utf8)) == nil)
        #expect(OpenAlexAuthor(line: Data(#"{"display_name":"cut"#.utf8)) == nil)
    }

    @Test(arguments: [
        ("Nasywa Al-Khwarizmi", ["Nasywa", "Khwarizmi"]), ("J. R. Verdezoto", []),
        ("José Verdezoto-Pérez, PhD", ["José", "Verdezoto", "Pérez"]),
        ("KWAME NKRUMAH", ["Kwame", "Nkrumah"]), ("Ida\tBarth\nLee", ["Ida", "Barth", "Lee"]),
        ("Nkrumah", []),
        ("Dr. Maria (Mia) de la Cruz", ["Maria", "Cruz"]), ("Anna B2B Smith", ["Anna", "Smith"]),
        ("Анна Smith Jones", ["Smith", "Jones"]), ("DiCaprio McDonald", ["DiCaprio", "McDonald"]),
        ("one two three", []), ("A Study Of The Many Very Long Titles", []),
    ])
    internal func `D-494 a full name gives its names without titles, initials, or small words`(
        full: String, words: [String]
    ) {
        #expect(PersonName.words(of: full).map(\.spelling) == words)
    }

    @Test
    internal func `D-496 the files are counted by name and country, and a cut-off run goes on`()
        async throws
    {
        let root = try TemporaryRoot()
        let lines = [
            Self.line("Nasywa Putri", ["ID"]), Self.line("Nasywa Smith", ["ID", "US"]),
            Self.line("Alone", ["US"]),
        ]
        let manifest =
            #"{"date":"2026-10-14","files":["#
            + #"{"url":"s3://openalex/data/jsonl/authors/p.gz","meta":{"record_count":3}}]}"#
        let transport = StubTransport(answers: [
            PipelineConstants.openAlexManifest: Data(manifest.utf8),
            Self.part: try GzipWriter.gzip(Data(lines.joined(separator: "\n").utf8)),
        ])
        let report = { @Sendable (line: String) in
            _ = #expect(line.contains("files"))
        }
        let crawler = OpenAlexCrawler(
            transport: transport, root: root.url, filesAtOnce: 2, report: report)
        let table = try await crawler.crawl()
        #expect(table.path == "data/raw/openalex/names-2026-10-14.tsv.gz")
        var rows: [String] = []
        try GzipLineStream(url: root.url.appendingPathComponent(table.path), path: table.path)
            .forEachLine { rows.append(String(bytes: $0, encoding: .utf8) ?? "") }
        #expect(rows == ["Nasywa\t2\tID:2,US:1", "Putri\t1\tID:1", "Smith\t1\tID:1,US:1"])
        // The counts of a file already read are not made again.
        let again = OpenAlexCrawler(
            transport: StubTransport(answers: [
                PipelineConstants.openAlexManifest: Data(manifest.utf8)
            ]),
            root: root.url,
            filesAtOnce: 1,
            report: report
        )
        #expect(try await again.crawl().sha256 == table.sha256)
    }
}
