import Foundation
import PronounceKit
import Testing

@testable import PronouncePipeline

/// Tests of the list of well-known people (REQ-GEN-14, D-495).
internal struct KnownPeopleTests {
    /// An answer of Wikidata.
    ///
    /// - Parameters:
    ///   - rows: The rows, their cells separated by a bar; the first is an item's number.
    ///   - columns: How many columns.
    /// - Returns: The table.
    /// - Throws: An error for a broken row.
    private static func table(_ rows: [String], columns: Int) throws -> WikidataTable {
        let lines = rows.map { row in
            let cells = row.split(separator: "|", omittingEmptySubsequences: false)
            let item = "<http://www.wikidata.org/entity/Q\(cells[0])>"
            return ([item] + cells.dropFirst().map(String.init)).joined(separator: "\t")
        }
        return try WikidataTable(
            Data((["?h"] + lines).joined(separator: "\n").utf8), file: "test", columns: columns)
    }

    /// Five people: a German, a Russian under two spellings, an Ethiopian, one of no known
    /// country, and one whose label is not in Latin letters.
    ///
    /// - Returns: The list.
    /// - Throws: An error for a broken row.
    private static func people() throws -> KnownPeople {
        KnownPeople(
            names: [
                try table(
                    [
                        #"1|314|"Karl Marx"@en"#, #"2|200|"Fyodor Dostoyevsky"@en"#,
                        #"3|40|"Abebe Bikila"@en"#, #"4|12|"John Smith (poet)"@en"#,
                        #"6|11|"Karl Marx"@en"#, #"7|15|"\"Weird Al\" Yankovic"@en"#,
                        #"8|99|"John XXIII 23"@en"#,
                    ], columns: 3),
                try table([#"1|314|"K. Marx"@mul"#, #"5|90|"Овсей"@mul"#], columns: 3),
            ],
            about: try table([#"1|"German philosopher (1818–1883)"@en"#], columns: 2),
            titles: try table([#"2|"Fyodor Dostoevsky"@en"#], columns: 2),
            countries: try table(
                [
                    #"1|<c1>|"Prussia"@en"#, #"3|<c2>|"Ethiopian Empire"@en"#,
                    #"3|<c3>|"Ethiopia"@en"#, #"3|<c4>|"Derg"@en"#,
                    #"2|<c5>|"Russian Empire"@en"#,
                ], columns: 3),
            world: WorldCountries(text: "DE\tGermany\n-\tPrussia\n")
        )
    }

    @Test
    internal func `REQ-GEN-14 people are listed once, the best known first, with their facts`()
        throws
    {
        let people = try Self.people().people
        #expect(
            people.map(\.name) == [
                "Karl Marx", "Fyodor Dostoyevsky", "Abebe Bikila", #""Weird Al" Yankovic"#,
                "John Smith",
            ])
        #expect(people[0].about == "German philosopher (1818–1883)")
        #expect(people[2].countries == ["Ethiopian Empire", "Ethiopia"])
        #expect(people.map(\.area) == [.west, .other, .other, .unknown, .unknown])
    }

    @Test
    internal func `REQ-GEN-14 a person whom the app has under another spelling is not asked`()
        throws
    {
        let missing = try Self.people().missing(from: ["fyodordostoevsky", "johnsmith"])
        // Those from outside the West come first, whatever their fame (D-494).
        #expect(missing.map(\.name) == ["Abebe Bikila", #""Weird Al" Yankovic"#, "Karl Marx"])
    }

    @Test(arguments: [("fr||", 1), ("ru|Иван Петров|", 2), ("||", 1)])
    internal func `REQ-GEN-14 a person with only a language, or none, keeps the American sound`(
        rest: String, sounds: Int
    ) throws {
        let name = "Ivan Petrov"
        guard
            case .record(let answer) = ShortAnswer.read("\(name)|ˌivɑn ˈpɛtɹɔf|\(rest)", for: name)
        else {
            Issue.record("the answer is refused")
            return
        }
        let person = try GeneratedImporter.person(answer, about: "painter")
        #expect(person.kind == .person)
        #expect(person.context == name)
        #expect(person.detail == "painter")
        #expect(person.pronunciations.first?.ipa == "ˌivɑn ˈpɛtɹɔf")
        #expect(person.pronunciations.count == sounds)
    }

    @Test
    internal func `REQ-GEN-14 an answer that makes no person stops the build`() throws {
        let answer = try Record(
            spelling: "Ivan Petrov",
            kind: .name,
            pronunciations: [RecordPronunciation(ipa: "ˌivɑn ˈpɛtɹɔf")])
        #expect(throws: PipelineError.self) {
            try GeneratedImporter.person(answer, about: "a line\nbreak")
        }
    }
}
