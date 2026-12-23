import Foundation
import PronounceKit
import Testing

@testable import PronouncePipeline

/// Tests of the evidence joined about a description (REQ-REV-8, REQ-REV-9, REQ-REV-11,
/// REQ-REV-13).
internal struct DescriptionEvidenceTests {
    /// A page of meanings with a line about a coin, among others.
    private static let albus = """
        {{wiktionary|albus}}
        '''Albus''' may refer to:
        ==People==
        * [[Albus Smith]] (born 1980), a rower
        * [[Mark Albus]], a judge
        ==Other uses==
        * [[Albus Dumbledore]], headmaster in the ''[[Harry Potter]]'' novels
        * [[Albus (coin)]], a silver coin of Germany<ref>A note.</ref>
        ==See also==
        * [[Albuquerque, New Mexico|Albuquerque]], a silver city
        """

    /// The evidence about an entry.
    ///
    /// - Parameters:
    ///   - entry: The entry.
    ///   - pages: The pages Wikipedia answered.
    ///   - redirects: Where titles lead.
    ///   - defined: Lines of the Wiktionary extract.
    /// - Returns: The pieces.
    /// - Throws: An error if an answer cannot be read.
    private static func pieces(
        _ entry: Entry,
        _ pages: [[String: Any]],
        redirects: [String: String] = [:],
        defined: [Data] = []
    ) throws -> [EvidencePiece] {
        var wikipedia = WikipediaEvidence()
        try wikipedia.read(Data(EvidenceFixture.answer(pages, redirects: redirects).utf8))
        var wiktionary = WiktionaryDefinitions(of: [entry.spelling])
        for line in defined {
            wiktionary.read(line)
        }
        let described = try #require(DescribedEntry(entry, popularity: 1))
        return DescriptionEvidence(wikipedia: wikipedia, wiktionary: wiktionary)
            .pieces(for: described, hidesShortDescription: false)
    }

    @Test
    internal func `REQ-REV-8 an article gives its short description and its first sentence`()
        throws
    {
        let text = """
            {{Short description|Massif}}
            {{Infobox mountain | name = Arlberg | height = {{convert|1793|m}} }}
            [[File:Arlberg.jpg|thumb|The pass in [[winter]]]]
            <!-- A comment. -->
            The '''Arlberg''' ({{IPA|de|ˈaʁlbɛʁk}}) is a [[massif]] | between ''Vorarlberg'' and \
            [[Tyrol (state)|Tyrol]], {{convert|80|km}} from Innsbruck.<ref>Somebody.</ref>

            A second paragraph.
            """
        let pieces = try Self.pieces(
            EvidenceFixture.entry("Arlberg Pass", .place, "Pass in Austria"),
            [EvidenceFixture.page("Arlberg", text, short: "Massif in ''Austria''")],
            redirects: ["Arlberg Pass": "Arlberg"])
        #expect(
            pieces == [
                EvidencePiece(
                    text:
                        "Wikipedia, Arlberg (Massif in Austria): The Arlberg is a massif / between "
                        + "Vorarlberg and Tyrol, 80 km from Innsbruck.",
                    link: "https://en.wikipedia.org/wiki/Arlberg")
            ])
    }

    @Test
    internal func `REQ-REV-8 a page of meanings gives the lines nearest to the description first`()
        throws
    {
        let pieces = try Self.pieces(
            EvidenceFixture.entry("Albus", .fiction, "Headmaster", context: "Harry Potter"),
            [EvidenceFixture.meanings("Albus", Self.albus)])
        #expect(
            pieces.map(\.text) == [
                "Wikipedia, Albus may be: Albus Dumbledore, headmaster in the "
                    + "Harry Potter novels",
                "Wikipedia, Albus may be: Albus Smith (born 1980), a rower",
                "Wikipedia, Albus may be: Mark Albus, a judge",
            ])
        // The lines under "See also" name other things.
        let coin = try Self.pieces(
            EvidenceFixture.entry("Albus", .brand, "Silver bars"),
            [EvidenceFixture.meanings("Albus", Self.albus)])
        #expect(coin.first?.text.hasSuffix("a silver coin of Germany") == true)
        #expect(!coin.contains { $0.text.contains("Albuquerque") })
    }

    @Test
    internal func `REQ-REV-8 a form is followed once to the word it is one of`() throws {
        let pieces = try Self.pieces(
            EvidenceFixture.entry("Ares", .myth, "God of war"),
            [EvidenceFixture.missing("Ares")],
            defined: [
                EvidenceFixture.defined(
                    "Ares",
                    "name",
                    [#"{"glosses": ["Alternative form of Arês."], "alt_of": [{"word": "Arês"}]}"#]
                ),
                EvidenceFixture.defined(
                    "Arês",
                    "name",
                    [
                        #"{"glosses": ["The Greek god of war."]}"#,
                        #"{"glosses": ["Form of X."], "form_of": [{"word": "X"}]}"#,
                    ]
                ),
                // Another part of speech of that word is no form of this one.
                EvidenceFixture.defined("Arês", "noun", [#"{"glosses": ["A battle."]}"#]),
                EvidenceFixture.defined(
                    "Ares", "name", [#"{"glosses": ["Synonym of Mars (god)."]}"#]),
                EvidenceFixture.defined("Mars", "name", [#"{"glosses": ["God of war."]}"#]),
                Data(#"{"word": "Ares", "lang": "German", "lang_code": "de"}"#.utf8),
            ])
        #expect(
            pieces == [
                EvidencePiece(
                    text: "Wiktionary, proper noun: form of Arês: The Greek god of war.",
                    link: "https://en.wiktionary.org/wiki/Ar%C3%AAs"),
                EvidencePiece(
                    text: "Wiktionary, proper noun: form of Mars: God of war.",
                    link: "https://en.wiktionary.org/wiki/Mars"),
            ])
    }

    @Test
    internal func `REQ-REV-9 a line's evidence is cut, the first piece always there`() throws {
        let long = String(repeating: "word ", count: 200)
        let glosses = (1...9).map { #"{"glosses": ["\#($0) \#(long)"]}"# }
        let pieces = try Self.pieces(
            EvidenceFixture.entry("Arlberg", .place, "Pass"),
            [EvidenceFixture.page("Arlberg", "The '''Arlberg''' is " + long)],
            defined: [EvidenceFixture.defined("Arlberg", "noun", glosses)])
        #expect(pieces[0].text.hasSuffix("word…"))
        #expect(pieces.count > 1)
        let length = pieces.map(\.text.count).reduce(0, +)
        #expect(length <= PipelineConstants.evidenceLineLength)
    }

    @Test
    internal func `REQ-REV-13 a split word has the first definitions of each part of speech`() {
        var wiktionary = WiktionaryDefinitions(of: ["bass"])
        let lines = [
            EvidenceFixture.defined(
                "bass",
                "noun",
                [
                    #"{"glosses": ["Old."], "tags": ["obsolete"]}"#,
                    #"{"glosses": ["Music:", "A low sound."]}"#, #"{"glosses": ["A singer."]}"#,
                    #"{"glosses": ["A guitar."]}"#,
                ]
            ),
            EvidenceFixture.defined("bass", "noun", [#"{"glosses": ["A fish."]}"#]),
            EvidenceFixture.defined("bass", "adj", [#"{"glosses": ["Low."]}"#]),
            EvidenceFixture.defined("bass", "name", [#"{"glosses": ["A surname."]}"#]),
        ]
        for line in lines {
            wiktionary.read(line)
        }
        // Each origin's first sense comes before any origin's second.
        let text = CategoryLines.text(of: [DefinedWord("bass", from: wiktionary)])
        #expect(
            text == #"{"definitions":[{"gloss":"A low sound.","part":"noun"},"#
                + #"{"gloss":"A fish.","part":"noun"},{"gloss":"Low.","part":"adjective"},"#
                + #"{"gloss":"A singer.","part":"noun"},{"gloss":"A guitar.","part":"noun"},"#
                + #"{"gloss":"Old.","part":"noun"}],"spelling":"bass"}"# + "\n")
    }

    @Test
    internal func `REQ-REV-11 hidden lines are certain: a sourced and a planted description`()
        throws
    {
        var wikipedia = WikipediaEvidence()
        try wikipedia.read(
            Data(
                EvidenceFixture.answer([
                    EvidenceFixture.page(
                        "Casula",
                        "'''Casula''' is a suburb in the west of Sydney, Australia.",
                        short: "Suburb of Sydney, Australia"
                    ),
                    EvidenceFixture.page(
                        "Lowdham",
                        "'''Lowdham''' is a place with a church and a school.",
                        short: "Village in England"
                    ),
                    EvidenceFixture.page(
                        "Arlberg", "'''Arlberg''' is a mountain pass in Austria."),
                    EvidenceFixture.page("Nauru", "'''Nauru''' is an island country."),
                ]).utf8))
        let entries = try [
            EvidenceFixture.article("Casula", .place, "Suburb of Sydney, Australia"),
            // Its article's start does not say what its description says.
            EvidenceFixture.article("Lowdham", .place, "Village in England"),
            EvidenceFixture.entry("Arlberg", .place, "Mountain pass in Austria"),
            EvidenceFixture.entry("Nauru", .place, "Island country"),
        ]
        .compactMap { DescribedEntry($0, popularity: 1) }
        let evidence = DescriptionEvidence(
            wikipedia: wikipedia, wiktionary: WiktionaryDefinitions(of: []))
        let lines = ContextControls(evidence: evidence).lines(from: entries)
        let sourced = lines.filter { $0.control == .sourced }
        #expect(
            sourced.map { $0.line(number: 1) } == [
                "1 | Casula | place | Suburb of Sydney, Australia | 1 Wikipedia, Casula: Casula is "
                    + "a suburb in the west of Sydney, Australia."
            ])
        let planted = Set(lines.filter { $0.control == .planted }.map(\.question.cells))
        #expect(
            planted == [
                ["Arlberg", "place", "Island country"],
                ["Nauru", "place", "Mountain pass in Austria"],
            ])
    }
}
