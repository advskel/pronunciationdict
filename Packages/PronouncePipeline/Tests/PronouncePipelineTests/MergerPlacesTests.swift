import PronounceKit
import Testing

@testable import PronouncePipeline

/// Tests of the order of places with one spelling (REQ-IDX-3, D-362).
internal struct MergerPlacesTests {
    @Test
    internal func `D-362 places of one spelling come largest population first`() throws {
        let place = { (source: String, spelling: String, state: String) in
            try MergeFixture.specific(
                source, spelling, .place, ["ˌseɪnt ˈpɔl"], context: "\(spelling), \(state)")
        }
        let records = [
            try place("generated", "St. Paul", "Alaska"),
            try place("generated", "St. Paul", "Virginia"),
            try place("generated", "St. Paul", "Minnesota"),
            try place("generated", "St. Paul", "Arkansas"),
            try place("generated", "St. Paul", "Kansas"),
            try place("wikipedia", "Saint Paul", "Alaska"),
            // The names' own words, so that REQ-MRG-12 makes no entry for them; they sort first.
            try MergeFixture.name("generated", "Paul", ["pɔl"]),
            try MergeFixture.name("generated", "Saint", ["seɪnt"]),
        ]
        let populations = Merger.populations(of: [
            PlaceList.Place(name: "St. Paul", state: "Minnesota", population: 303_176),
            PlaceList.Place(name: "St. Paul", state: "Alaska", population: 413),
            PlaceList.Place(name: "St. Paul", state: "Kansas", population: 413),
            PlaceList.Place(name: "Saint Paul", state: "Alaska", population: 1),
        ])
        var merger = Merger(names: MergeFixture.names, wordRanks: [:])
        merger.placePopulations = populations
        let result = try merger.merge(records)
        // The listed places take the slots listed places held (Alaska, Kansas, Minnesota), the
        // largest first, a tie by context; Arkansas and Virginia, unlisted, keep theirs.
        #expect(
            result.entries.map(\.entry.context) == [
                "", "", "Saint Paul, Alaska", "St. Paul, Minnesota", "St. Paul, Arkansas",
                "St. Paul, Alaska", "St. Paul, Kansas", "St. Paul, Virginia",
            ])
        #expect(result.entries.map(\.sort) == Array(0..<records.count))
        // Without the list, REQ-IDX-3's order by context.
        let plain = try MergeFixture.merge(records)
        #expect(
            plain.entries.map(\.entry.context) == [
                "", "", "Saint Paul, Alaska", "St. Paul, Alaska", "St. Paul, Arkansas",
                "St. Paul, Kansas", "St. Paul, Minnesota", "St. Paul, Virginia",
            ])
    }

    @Test
    internal func `D-362 a place the list lacks keeps its slot between US places`() throws {
        let place = { (source: String, context: String) in
            try MergeFixture.specific(
                source, "Cambridge", .place, ["ˈkeɪmbɹɪdʒ"], context: context)
        }
        let records = [
            try place("generated", "Cambridge, Maryland"),
            try place("wikipedia", "Cambridge, New Zealand"),
            try place("generated", "Cambridge, Ohio"),
            try place("wikipedia", "Cambridge"),
        ]
        var merger = Merger(names: MergeFixture.names, wordRanks: [:])
        merger.placePopulations = Merger.populations(of: [
            PlaceList.Place(name: "Cambridge", state: "Maryland", population: 13_000),
            PlaceList.Place(name: "Cambridge", state: "Ohio", population: 10_000),
        ])
        // REQ-IDX-3's order, the US places already largest first.
        #expect(
            try merger.merge(records).entries.map(\.entry.context) == [
                "Cambridge", "Cambridge, Maryland", "Cambridge, New Zealand", "Cambridge, Ohio",
            ])
        merger.placePopulations = Merger.populations(of: [
            PlaceList.Place(name: "Cambridge", state: "Maryland", population: 13_000),
            PlaceList.Place(name: "Cambridge", state: "Ohio", population: 20_000),
        ])
        // The two US places swap; England's city and New Zealand's town keep their slots.
        #expect(
            try merger.merge(records).entries.map(\.entry.context) == [
                "Cambridge", "Cambridge, Ohio", "Cambridge, New Zealand", "Cambridge, Maryland",
            ])
    }

    @Test
    internal func `D-427 a place of another name keeps its slot among the largest (Albany)`() throws
    {
        let place = { (context: String) in
            try MergeFixture.specific(
                "wikipedia", "Albany", .place, ["ˈɔlbəni"], context: context)
        }
        var merger = Merger(names: MergeFixture.names, wordRanks: [:])
        merger.placePopulations = Merger.populations(of: [
            PlaceList.Place(name: "Albany", state: "Georgia", population: 67_000),
            PlaceList.Place(name: "Albany", state: "New York", population: 100_000),
            PlaceList.Place(name: "New Albany", state: "Indiana", population: 38_000),
            PlaceList.Place(name: "Albany", state: "Ohio", population: 900),
        ])
        let contexts = [
            "New Albany, Indiana", "Albany, Ohio", "Albany, Georgia", "Albany, New York",
        ]
        #expect(
            try merger.merge(try contexts.map(place)).entries.map(\.entry.context) == [
                "Albany, New York", "Albany, Georgia", "Albany, Ohio", "New Albany, Indiana",
            ])
    }
}
