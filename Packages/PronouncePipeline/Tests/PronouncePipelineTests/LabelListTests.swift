import Testing

@testable import PronouncePipeline

/// Tests of the food, fiction, and names labels that `gaps` reads from Wikidata (D-389).
internal struct LabelListTests {
    @Test
    internal func `D-389 a label is kept as Wikidata writes it, or loses a dropped ending`() {
        let cases: [(String, String?)] = [
            ("Galadriel", "Galadriel"),
            ("tteokbokki", "tteokbokki"),
            ("cacio e pepe", "cacio e pepe"),
            ("Grüner Veltliner", "Grüner Veltliner"),
            ("smørrebrød", "smørrebrød"),
            ("d’Alquen", "d’Alquen"),
            ("Ó Súilleabháin", "Ó Súilleabháin"),
            ("Lutosławski", "Lutosławski"),
            ("Habsburg-Lothringen", "Habsburg-Lothringen"),
        ]
        for (label, name) in cases {
            #expect(LabelList.cleanedLabel(label, droppingEndings: []) == name, "\(label)")
        }
        let endings = PipelineConstants.foodDroppedEndings
        #expect(
            LabelList.cleanedLabel("Talisker distillery", droppingEndings: endings) == "Talisker")
        #expect(LabelList.cleanedLabel("Distillery", droppingEndings: endings) == "Distillery")
    }

    @Test
    internal func `D-389 other scripts, digits, marks, all capitals, and long labels go`() {
        for label in [
            "Αλέξανδρος", "R2-D2", "HAL 9000", "Chianti DOCG", "Savoiarde PAT", "Lilo & Stitch",
            "Peter Pan (1953)", "The Lord of the Rings", "\"Hamlet\"", "-ville",
        ] {
            #expect(LabelList.cleanedLabel(label, droppingEndings: []) == nil, "\(label)")
        }
    }

    @Test
    internal func `D-389 one label a search key, the highest count first`() throws {
        let data = WikidataRowsTests.answer([
            (label: "Webern", count: 60), (label: "Smith", count: 979),
            (label: "smith", count: 12), (label: "Kusama", count: 20),
            (label: "Ηράκλειτος", count: 500), (label: "Aabel", count: 20),
        ])
        let list = try LabelList.read(data, file: "n", droppingEndings: [])
        #expect(list.labels.map(\.name) == ["Smith", "Webern", "Aabel", "Kusama"])
        #expect(list.labels.map(\.count) == [979, 60, 20, 20])
    }
}
