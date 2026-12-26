import Foundation
import Testing

@testable import PronouncePipeline

/// Tests of the counts of Wikidata's people (D-494, REQ-SRC-5).
internal struct WikidataPeopleCrawlerTests {
    /// The languages other than the two asked of everyone.
    private static let others = [
        "tr", "az", "uz", "id", "ms", "vi", "sw", "ha", "yo", "ig", "so", "tk", "ku", "zu", "xh",
        "mg", "fr", "de", "es", "nl", "pl", "sq",
    ]

    /// An answer as QLever writes it.
    ///
    /// - Parameter rows: The rows: an item's number, a bar, and the value.
    /// - Returns: The text.
    private static func answer(_ rows: [String]) -> String {
        let lines = rows.map { row in
            let cells = row.split(separator: "|", maxSplits: 1)
            return "<http://www.wikidata.org/entity/Q\(cells[0])>\t\(cells[1])"
        }
        return (["?h\t?l"] + lines).map { $0 + "\n" }.joined()
    }

    @Test
    internal func `D-494 each person counts once, by the first label, with codes and articles`()
        async throws
    {
        let root = try TemporaryRoot()
        let place = { (number: Int) in "<http://www.wikidata.org/entity/Q\(number)>" }
        var answers = [
            "names": [#"30|"United States"@en"#, #"9|"Prussia"@en"#],
            "codes": [#"30|"US""#],
            "country": ["1|\(place(30))", "1|\(place(9))", "2|\(place(30))"],
            "links": ["1|12"],
            "l_en": [#"1|"Ada \"Zib\" Verdezoto"@en"#, #"3|"Анна Каренина"@en"#],
            "l_mul": [#"1|"Other Person"@mul"#, #"2|"Nasywa Verdezoto"@mul"#],
            "items": [#"7|"Zmeko"@mul"#, #"8|"Two Words"@en"#],
        ]
        for language in Self.others {
            answers["l_\(language)"] = []
        }
        for (name, rows) in answers {
            try root.write(
                Data(Self.answer(rows).utf8), to: "data/work/wikidata_everyone/\(name).0.tsv")
        }
        let crawler = WikidataPeopleCrawler(
            transport: StubTransport(answers: [:]),
            pause: RecordedPause(),
            root: root.url,
            date: "2026-12-25"
        ) { line in
            #expect(line.contains("people"))
        }
        let table = try await crawler.crawl()
        var rows: [String] = []
        try GzipLineStream(url: root.url.appendingPathComponent(table.path), path: table.path)
            .forEachLine { rows.append(String(bytes: $0, encoding: .utf8) ?? "") }
        #expect(
            rows == [
                "Ada\t1\tPrussia:1,US:1\t12\t0", "Nasywa\t1\tUS:1",
                "Verdezoto\t2\tUS:2,Prussia:1\t12\t0", "Zmeko\t0\t\t0\t1",
            ])
    }
}
