import Foundation
import Testing

@testable import PronouncePipeline

/// Tests of the rows of a Wikidata query's answer that the lists of D-389 read.
internal struct WikidataRowsTests {
    /// An answer of a query service with these rows.
    ///
    /// - Parameter rows: The rows, each item written as the address of that name.
    /// - Returns: The answer's bytes.
    internal static func answer(_ rows: [WikidataRows.Row]) -> Data {
        let bindings = rows.map { row in
            var binding: [String: [String: String]] = [
                "item": ["type": "uri", "value": "http://www.wikidata.org/entity/\(row.item)"],
                "label": ["type": "literal", "xml:lang": "en", "value": row.label],
                "n": ["type": "literal", "value": String(row.count)],
            ]
            if let state = row.state {
                binding["state"] = ["type": "literal", "xml:lang": "en", "value": state]
            }
            if let universe = row.universe {
                binding["universe"] = ["type": "literal", "xml:lang": "en", "value": universe]
            }
            return binding
        }
        let object: [String: Any] = [
            "head": ["vars": ["item", "label", "n", "state", "universe"]],
            "results": ["bindings": bindings],
            "meta": ["query-time-ms": 1],
        ]
        return (try? JSONSerialization.data(withJSONObject: object)) ?? Data()
    }

    /// An answer whose rows have no state, each its own item.
    ///
    /// - Parameter rows: Each row's English label and count.
    /// - Returns: The answer's bytes.
    internal static func answer(_ rows: [(label: String, count: Int)]) -> Data {
        answer(
            rows.enumerated().map { index, row in
                WikidataRows.Row(
                    item: "Q\(index + 1)", label: row.label, count: row.count, state: nil)
            })
    }

    @Test
    internal func `D-389 each row gives its item, label, count, and state`() throws {
        let data = Self.answer([
            WikidataRows.Row(item: "Q1", label: "Wakulla County", count: 35, state: "Florida"),
            WikidataRows.Row(item: "Q2", label: "Mississippi River", count: 120, state: nil),
        ])
        let rows = try WikidataRows.read(data, file: "w").rows
        #expect(rows.map(\.item) == ["Q1", "Q2"].map { "http://www.wikidata.org/entity/\($0)" })
        #expect(rows.map(\.label) == ["Wakulla County", "Mississippi River"])
        #expect(rows.map(\.count) == [35, 120])
        #expect(rows.map(\.state) == ["Florida", nil])
    }

    @Test
    internal func `D-389 an answer that is not a query's JSON is refused`() {
        #expect(throws: PipelineError.self) { try WikidataRows.read(Data("{}".utf8), file: "w") }
        let text =
            #"{"results": {"bindings": [{"item": {"value": "Q1"}, "label": {"value": "Smith"}, "#
            + #""n": {"value": "many"}}]}}"#
        let notANumber = Data(text.utf8)
        #expect(throws: PipelineError.self) { try WikidataRows.read(notANumber, file: "w") }
    }
}
