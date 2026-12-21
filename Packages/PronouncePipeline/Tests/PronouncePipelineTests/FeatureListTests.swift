import Testing

@testable import PronouncePipeline

/// Tests of the US features that `gaps` reads from Wikidata (D-389).
internal struct FeatureListTests {
    @Test
    internal func `D-389 a feature loses one generic word at each end`() {
        let cases = [
            ("Wakulla County", "Wakulla"),
            ("Lake Pend Oreille", "Pend Oreille"),
            ("Pend Oreille River", "Pend Oreille"),
            ("Sangre de Cristo Mountains", "Sangre de Cristo"),
            ("Mount Rainier", "Rainier"),
            ("Kisatchie National Forest", "Kisatchie"),
            ("Matanuska-Susitna Borough", "Matanuska-Susitna"),
            ("South Fork Skokomish River", "Skokomish"),
            ("Mackinac Island", "Mackinac"),
            ("Lake Lake", "Lake"),
            ("Lake", "Lake"),
            ("Mississippi", "Mississippi"),
        ]
        for (label, name) in cases {
            #expect(FeatureList.name(of: label) == name, "\(label)")
        }
    }

    @Test
    internal func `D-389 the context is the label and its one state, else the label alone`()
        throws
    {
        let data = WikidataRowsTests.answer([
            WikidataRows.Row(item: "Q1", label: "Wakulla County", count: 35, state: "Florida"),
            WikidataRows.Row(item: "Q2", label: "Withlacoochee River", count: 9, state: "Florida"),
            WikidataRows.Row(item: "Q2", label: "Withlacoochee River", count: 9, state: "Georgia"),
            WikidataRows.Row(item: "Q3", label: "Kancamagus", count: 4, state: nil),
            WikidataRows.Row(
                item: "Q4", label: "Mount Kancamagus", count: 3, state: "New Hampshire"),
            WikidataRows.Row(
                item: "Q5", label: "Pend Oreille County", count: 30, state: "Washington"),
            WikidataRows.Row(item: "Q6", label: "Lake Pend Oreille", count: 14, state: "Idaho"),
            WikidataRows.Row(item: "Q7", label: "Mount Ναός", count: 50, state: nil),
        ])
        let list = try FeatureList.read(data, file: "f")
        #expect(
            list.features == [
                FeatureList.Feature(
                    name: "Wakulla", context: "Wakulla County, Florida", sitelinks: 35),
                FeatureList.Feature(
                    name: "Pend Oreille",
                    context: "Pend Oreille County, Washington",
                    sitelinks: 30
                ),
                FeatureList.Feature(
                    name: "Withlacoochee", context: "Withlacoochee River", sitelinks: 9),
                FeatureList.Feature(name: "Kancamagus", context: "", sitelinks: 4),
            ])
    }
}
