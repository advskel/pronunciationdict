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

    /// A dictionary with some entries.
    ///
    /// - Parameters:
    ///   - people: The spellings of its persons, each with its context after a bar, if it has one.
    ///   - names: The spellings of its names and myths.
    ///   - others: The spellings of its other entries.
    /// - Returns: What it has.
    private static func taken(
        people: [String] = [], names: [String] = [], others: [String] = []
    ) -> TakenNames {
        let persons = people.map { person in
            let cells = person.split(separator: "|").map(String.init)
            return (spelling: cells[0], context: cells.last ?? "")
        }
        return TakenNames(
            spellings: [.person: persons.map(\.spelling), .name: names, .word: others],
            rareNames: [],
            people: persons)
    }

    /// The people of some labels, all with an article in English.
    ///
    /// - Parameter labels: The labels, with the titles of the articles.
    /// - Returns: The list, in the labels' order.
    /// - Throws: An error for a broken row.
    private static func people(_ labels: [(label: String, title: String)]) throws -> KnownPeople {
        KnownPeople(
            names: [
                try table(
                    labels.enumerated().map { "\($0)|\(99 - $0)|\"\($1.label)\"@en" }, columns: 3)
            ],
            about: try other(),
            titles: try table(
                labels.enumerated().map { "\($0)|\"\($1.title)\"@en" }, columns: 2),
            countries: try table(["99|<c>|\"Spain\"@en"], columns: 3),
            world: WorldCountries(text: "")
        )
    }

    /// A table of two columns with a row about nobody of the test.
    ///
    /// - Returns: The table.
    /// - Throws: An error for a broken row.
    private static func other() throws -> WikidataTable {
        try table(["99|\"nothing\"@en"], columns: 2)
    }

    /// Four people with 3, 4, 5, and 4 countries, one of them twice, in the file's order.
    ///
    /// - Returns: The list.
    /// - Throws: An error for a broken row.
    private static func travelers() throws -> KnownPeople {
        let rows = [
            (1, ["Spain", "Italy", "Argentina"]),
            (2, ["France", "Germany", "Italy", "Spain"]),
            (3, ["Russia", "Soviet Union", "Ukraine", "Poland", "Latvia"]),
            (4, ["Russia", "Soviet Union", "Russia", "Ukraine", "Poland", "Latvia"]),
        ]
        return KnownPeople(
            names: [
                try table(
                    [
                        "1|50|\"Ana One\"@en", "2|40|\"Bo Two\"@en", "3|30|\"Cy Three\"@en",
                        "4|20|\"Di Four\"@en",
                    ],
                    columns: 3)
            ],
            about: try Self.other(),
            titles: try Self.other(),
            countries: try table(
                rows.flatMap { item, lands in
                    lands.map { "\(item)|<c>|\"\($0)\"@en" }
                }, columns: 3),
            world: WorldCountries(text: "ES\tSpain\nIT\tItaly\nAR\tArgentina\n")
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
        #expect(people[2].countries == ["Ethiopian Empire", "Ethiopia", "Derg"])
        #expect(people.map(\.area) == [.west, .other, .other, .unknown, .unknown])
    }

    @Test
    internal func `REQ-GEN-14 a person is shown with up to four countries, each once`() throws {
        let people = try Self.travelers().people
        #expect(people[0].countries == ["Spain", "Italy", "Argentina"])
        #expect(people[1].countries == ["France", "Germany", "Italy", "Spain"])
        #expect(people[2].countries == ["Russia", "Soviet Union", "Ukraine", "Poland"])
        #expect(people[3].countries == ["Russia", "Soviet Union", "Ukraine", "Poland"])
        // The part of the world is that of all the countries, not of the four shown.
        #expect(people.map(\.area) == [.west, .other, .other, .other])
        #expect(PipelineConstants.directCountries == 2)
    }

    @Test
    internal func `REQ-GEN-14 a label is composed, and a look-alike letter is made Latin`()
        throws
    {
        let names = try Self.table(
            [
                "1|50|\"\u{0391}rda G\u{00FC}ler\"@en", "2|40|\"Ro\u{0308}mler Smith\"@en",
                "3|30|\"Tara Name in kannada -\u{0CA4}\u{0CBE}\u{0CB0}\"@en",
                "4|20|\"Ivan Na\u{0435}\"@en",
            ], columns: 3)
        let people = KnownPeople(
            names: [names],
            about: try Self.other(),
            titles: try Self.other(),
            countries: try Self.table(["99|<c>|\"Spain\"@en"], columns: 3),
            world: WorldCountries(text: "")
        )
        #expect(
            people.people.map(\.name) == ["Arda G\u{00FC}ler", "R\u{00F6}mler Smith", "Ivan Nae"])
        #expect(
            people.missing(from: Self.taken(people: ["Arda Güler"])).map(\.name) == [
                "R\u{00F6}mler Smith", "Ivan Nae",
            ])
    }

    @Test
    internal func `REQ-GEN-14 a person whom the app has under another spelling is not asked`()
        throws
    {
        let missing = try Self.people().missing(
            from: Self.taken(people: ["Fyodor Dostoevsky", "John Smith"]))
        // Those from outside the West come first, whatever their fame (D-494).
        #expect(missing.map(\.name) == ["Abebe Bikila", #""Weird Al" Yankovic"#, "Karl Marx"])
    }

    @Test
    internal func `REQ-GEN-14 only the person or a name of the words keeps someone off the list`()
        throws
    {
        let people = try Self.people([
            ("Anne Frank", "Anne Frank"), ("Xavi Hernández", "Xavi"),
            ("Jesus Christ", "Jesus"), ("Sting", "Sting"), ("Zheng-He", "Zheng He"),
            ("Li Bai", "Li Bai"), ("Rosa Parks", "Rosa Parks"),
        ])
        let missing = people.missing(
            from: Self.taken(
                people: ["Rosa Parks"],
                names: ["Xavi", "jesus christ", "Zhéng He", "Libai"],
                others: ["Annefrank", "sting"]))
        // The asteroid Annefrank, the name Xavi, and the rare name Libai are other things.
        #expect(missing.map(\.name) == ["Anne Frank", "Xavi Hernández", "Li Bai"])
    }

    @Test
    internal func `REQ-GEN-14 a person said otherwise or in part is asked (D-534)`() throws {
        let people = try Self.people([
            ("Lil Uzi Vert", "Lil Uzi Vert"), ("Markiplier", "Markiplier"),
            ("Albert Einstein", "Albert Einstein"), ("Rosa Parks", "Rosa Parks"),
        ])
        let dictionary = Self.taken(people: [
            "Symere Bysil|Lil Uzi Vert", "Fischbach|Markiplier", "Einstein|Albert Einstein",
            "Rosa Parks|Rosa Parks", "Taryn Kloth|Taryn Brasher", "Kloth|Ann Kloth",
            "Mary Moe|Mary Roe (singer)", "Jo Doe|A/B", "Dee|Cy Coe", "Vella|2022 Elections",
            "Cy Coe|Cy Coe",
        ])
        #expect(
            people.missing(from: dictionary).map(\.name) == [
                "Lil Uzi Vert", "Markiplier", "Albert Einstein",
            ])
        // Those of no list too, but not where the surname alone is said, nor where another entry
        // says the name, nor what is no name.
        #expect(people.otherwiseNamed(in: dictionary) == ["Mary Roe", "Taryn Brasher"])
    }

    @Test
    internal func `REQ-GEN-14 a numbered title is not asked but stays in the label (D-526)`()
        throws
    {
        let duke = "Arthur Wellesley, 1st Duke of Wellington"
        let people = try Self.people([
            (duke, duke), ("50 Cent", "50 Cent"), ("Ivan 3 May 1901", "Ivan"),
            ("John XXIII 23", "John XXIII"), ("William Thomson, 1st Baron Kelvin", "Lord Kelvin"),
        ])
        #expect(
            people.people.map(\.name) == ["Arthur Wellesley", "50 Cent", "William Thomson"])
        #expect(people.people.first?.label == duke)
        // Under the whole label or the article's title the app may have the person already.
        let missing = people.missing(
            from: Self.taken(people: [duke, "Lord Kelvin"]))
        #expect(missing.map(\.name) == ["50 Cent"])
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
        let person = try GeneratedImporter.person(
            answer, spelled: name, label: name, about: "painter")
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
            try GeneratedImporter.person(
                answer, spelled: answer.spelling, label: answer.spelling, about: "a line\nbreak")
        }
    }
}
