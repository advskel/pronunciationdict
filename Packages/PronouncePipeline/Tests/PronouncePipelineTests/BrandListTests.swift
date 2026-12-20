import Foundation
import Testing

@testable import PronouncePipeline

/// Tests of the brands that `gaps` reads from Wikidata (D-386).
internal struct BrandListTests {
    /// An answer of Wikidata's query service with these rows.
    ///
    /// - Parameter rows: Each row's English label and sitelinks.
    /// - Returns: The answer's bytes.
    private static func answer(_ rows: [(label: String, sitelinks: String)]) -> Data {
        let bindings = rows.map { row in
            [
                "item": ["type": "uri", "value": "http://www.wikidata.org/entity/Q1"],
                "label": ["type": "literal", "xml:lang": "en", "value": row.label],
                "s": ["type": "literal", "value": row.sitelinks],
            ]
        }
        let object: [String: Any] = [
            "head": ["vars": ["item", "label", "s"]], "results": ["bindings": bindings],
        ]
        return (try? JSONSerialization.data(withJSONObject: object)) ?? Data()
    }

    @Test
    internal func `D-386 a brand loses a leading The and its legal words`() {
        let cases: [(String, String?)] = [
            ("The Coca-Cola Company", "Coca-Cola"),
            ("Audi AG", "Audi"),
            ("Koninklijke Philips N.V.", "Koninklijke Philips"),
            ("Apple Inc.", "Apple"),
            ("Hyundai Motor Company", "Hyundai Motor"),
            ("CeraVe", "CeraVe"),
            ("La Roche-Posay", "La Roche-Posay"),
            ("Nescafé", "Nescafé"),
            ("Rubik's Cube", "Rubik's Cube"),
            ("Johnson & Johnson", "Johnson & Johnson"),
            ("Group", "Group"),
        ]
        for (label, name) in cases {
            #expect(BrandList.cleanedName(label) == name, "\(label)")
        }
    }

    @Test
    internal func `D-386 digits, other marks, and long names are left out`() {
        for label in [
            "7-Eleven", "3M", "Yahoo!", "Pizza Hut (Australia)", "Sveriges Television Och Radio",
            "Q8", "\"Merck\"",
        ] {
            #expect(BrandList.cleanedName(label) == nil, "\(label)")
        }
    }

    @Test
    internal func `D-386 one brand a search key, the most sitelinks first`() throws {
        let data = Self.answer([
            ("Olaplex", "2"), ("CeraVe", "3"), ("Givenchy", "46"), ("Cerave", "5"),
            ("Aveeno", "6"), ("Audi AG", "80"), ("Audi", "90"), ("7-Eleven", "50"),
        ])
        let list = try BrandList.read(data, file: "b")
        #expect(list.brands.map(\.name) == ["Audi", "Givenchy", "Aveeno", "Cerave", "Olaplex"])
        #expect(list.brands.map(\.sitelinks) == [90, 46, 6, 5, 2])
    }

    @Test
    internal func `D-386 an answer that is not the query's JSON is refused`() {
        #expect(throws: PipelineError.self) { try BrandList.read(Data("{}".utf8), file: "b") }
        #expect(throws: PipelineError.self) {
            try BrandList.read(Self.answer([("Audi", "many")]), file: "b")
        }
    }
}
