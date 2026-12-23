import Foundation
import PronounceKit
import Testing

@testable import PronouncePipeline

/// Tests of the lists of fictional names and of their lines and answers (D-403, REQ-CAT-7).
internal struct FictionalNamesTests {
    /// MTGJSON's card types: a plane, which is a name, and a land, which is none.
    private static let cardTypes =
        #"{"data": {"plane": {"subTypes": ["Ravnica"]}, "#
        + #""land": {"subTypes": ["Cave"]}}}"#

    /// The series table of the tests.
    ///
    /// - Returns: The table.
    /// - Throws: `PipelineError` when it cannot be read.
    private static func series() throws(PipelineError) -> FictionalSeries {
        try FictionalSeries(
            text: "universe\tseries\tscope\nStar Wars Legends\tStar Wars\tevery\n"
                + "Norse mythology\t-\tmyth\nGurth\t-\tnone\n",
            file: "s")
    }

    /// One of Wikidata's items with a universe.
    ///
    /// - Parameters:
    ///   - label: Its label.
    ///   - count: Its Wikipedia editions.
    ///   - universe: Its universe.
    /// - Returns: The row.
    private static func row(_ label: String, _ count: Int, _ universe: String?)
        -> WikidataRows.Row
    {
        WikidataRows.Row(item: label, label: label, count: count, universe: universe)
    }

    /// The names of the tests' lists.
    ///
    /// - Returns: The names.
    /// - Throws: `PipelineError` when a list cannot be read.
    private static func names() throws(PipelineError) -> FictionalNames {
        FictionalNames(
            universes: [
                row("Ahsoka Tano", 38, "Star Wars Legends"),
                row("Aargonar", 0, "Star Wars Legends"),
                // A universe the table lacks keeps only the names Wikipedia has.
                row("Kvothe", 0, "The Kingkiller Chronicle universe"),
                row("Zelda", 30, "universe of The Legend of Zelda"),
                row("Hrym", 12, "Norse mythology"), row("Gurth Guard", 9, "Gurth"),
                row("R2-D2", 60, "Star Wars Legends"),
            ],
            species: [row("Ditto", 9, nil)],
            listed: try FictionalNames.listed(
                "name\tseries\nKvothe\tThe Kingkiller Chronicle\n", file: "n"),
            magic: try FictionalNames.magic(
                Data(cardTypes.utf8), file: "m"),
            series: try series()
        )
    }

    @Test
    internal func `D-403 the names come by editions, then by hand, then Magic's`() throws {
        let names = try Self.names()
        #expect(
            names.names.map(\.text) == [
                "Ahsoka Tano", "Zelda", "Hrym", "Ditto", "Aargonar", "Kvothe", "Ravnica",
            ])
        #expect(
            names.names.map(\.series) == [
                "Star Wars", "The Legend of Zelda", "", "Pokémon", "Star Wars",
                "The Kingkiller Chronicle", "Magic: The Gathering",
            ])
    }

    @Test
    internal func `D-403 a longer name is asked word by word, with its series and the whole`()
        throws
    {
        let lines = try Self.names().lines
        #expect(
            lines.prefix(4).map(\.text) == [
                "Ahsoka | Star Wars | Ahsoka Tano", "Tano | Star Wars | Ahsoka Tano",
                "Zelda | The Legend of Zelda", "Hrym",
            ])
        for line in lines {
            #expect(GapLine(text: line.text) == line)
        }
        // A place's line is as it was.
        let place = GapLine(spelling: "Peabody", context: "Peabody, Massachusetts")
        #expect(place.text == "Peabody | Peabody, Massachusetts")
        #expect(GapLine(text: place.text) == place)
    }

    @Test
    internal func `REQ-CAT-7 a species or a name in ten editions is known`() throws {
        let known = try Self.names().known.mapValues { "\($0.text), \($0.series)" }
        #expect(
            known == [
                ExactText("zelda"): "Zelda, The Legend of Zelda",
                ExactText("ditto"): "Ditto, Pokémon",
            ])
    }

    @Test
    internal func `REQ-GEN-4 a fictional line is answered as fiction and takes its whole name`() {
        let line = GapLine(spelling: "Ahsoka", context: "Star Wars", detail: "Ahsoka Tano")
        let answer = { (kind: String, context: String) in
            #"{"spelling": "Ahsoka", "kind": "\#(kind)", \#(context)"prons": [{"ipa": "əˈsoʊkə"}]}"#
        }
        let kept = { (line: GapLine, answer: String) in
            ChunkCheck(lines: [line], canaries: [], answers: [answer], list: .fictionalNames).kept
        }
        let fiction = answer("fiction", #""context": "Star Wars", "#)
        #expect(kept(line, fiction).first?.detail == "Ahsoka Tano")
        #expect(kept(line, fiction).first?.kind == .fiction)
        #expect(kept(line, answer("place", #""context": "Star Wars", "#)).isEmpty)
        let myth = GapLine(spelling: "Ahsoka")
        #expect(kept(myth, answer("myth", "")).first?.kind == .myth)
        // Another list takes a god too, but nothing fictional.
        let other = { (kind: String) in
            ChunkCheck(lines: [myth], canaries: [], answers: [answer(kind, "")]).kept
        }
        #expect(other("myth").first?.kind == .myth)
        #expect(other("fiction").isEmpty)
    }

    @Test
    internal func `D-403 a table or a list with a bad line is refused`() {
        #expect(throws: PipelineError.self) {
            try FictionalSeries(text: "universe\tseries\tscope\nA\tB\tsome\n", file: "s")
        }
        #expect(throws: PipelineError.self) {
            try FictionalSeries(
                text: "universe\tseries\tscope\nA\tB\tevery\nA\tB\tevery\n", file: "s")
        }
        #expect(throws: PipelineError.self) {
            try FictionalNames.listed("name\tseries\nKvothe\n", file: "n")
        }
        #expect(throws: PipelineError.self) {
            try FictionalNames.magic(Data("[]".utf8), file: "m")
        }
    }
}
