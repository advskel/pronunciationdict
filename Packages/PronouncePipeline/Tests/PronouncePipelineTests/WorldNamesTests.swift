import Foundation
import PronounceKit
import PronounceStore
import Testing

@testable import PronouncePipeline

/// Tests of the list `world-names` and of its answers (REQ-GEN-1, REQ-ANS-3, D-470).
internal struct WorldNamesTests {
    /// Wikidata's answers for the names from around the world (D-470), whose one name the fixture
    /// has.
    internal static let peopleAnswers: [String: [(name: String, data: Data)]] = {
        let item = "<http://www.wikidata.org/entity/Q1>"
        let name = "\"Peabody\"@en"
        let table = { (cells: [String]) in
            Data("?a\t?b\n\(cells.joined(separator: "\t"))\n".utf8)
        }
        return [
            "wikidata": [
                ("names-en-1.tsv", table([item, name, "3"])),
                ("names-mul-1.tsv", table([item, name, "3"])),
            ],
            "wikidata_people": [
                ("no-family-name-1.tsv", table([item, item, name])),
                ("no-given-name-1.tsv", table([item, item, name])),
                ("countries-1.tsv", table([item, "9", "9"])),
                ("known-1.tsv", table([item, "12", name])),
                ("titles-1.tsv", table([item, name])),
            ],
        ]
    }()

    /// The fixture dictionary.
    private static let fixture = EvaluationTests.repository.appendingPathComponent(
        "data/fixtures/dictionary.sqlite")

    /// A record line of a name with one native form.
    ///
    /// - Parameters:
    ///   - spelling: The name.
    ///   - native: The native form's fields, without the label.
    ///   - kind: The kind.
    /// - Returns: The line.
    private static func answer(_ spelling: String, _ native: String, kind: String = "name")
        -> String
    {
        #"{"spelling": "\#(spelling)", "kind": "\#(kind)", "prons": [{"ipa": "ˈtɛst"}, "#
            + #"{\#(native), "label": "original"}]}"#
    }

    /// The native forms that the check keeps of one answer.
    ///
    /// - Parameters:
    ///   - spelling: The line.
    ///   - answer: The answer.
    /// - Returns: Each form's language and spelling, or none when the line fails.
    private static func kept(_ spelling: String, _ answer: String) -> [String] {
        let check = ChunkCheck(
            lines: [GapLine(spelling: spelling)],
            canaries: [],
            answers: [answer],
            list: .worldNames
        )
        let forms = (check.kept.first?.pronunciations ?? []).filter { $0.label == .original }
        return forms.map { form in
            [form.language.code, form.written?.text, form.written?.traditional]
                .compactMap(\.self).joined(separator: " ")
        }
    }

    /// The list made of small answers of Wikidata.
    ///
    /// - Returns: The list.
    /// - Throws: An error for a table that cannot be read.
    private static func names() throws -> WorldNames {
        let table = WikidataImporterTests.table
        return WorldNames(
            borne: WikidataImporter.names(in: [
                try table(
                    [
                        ["Q1", "\"Strapac\"@en", "2"], ["Q2", "\"Strapáč\"@en", "7"],
                        ["Q3", "\"J.\"@en", "90"], ["Q4", "\"Dieter\"@en", "80"],
                        ["Q5", "\"高橋\"@mul", "9"], ["Q6", "\"Wei (surname)\"@en", "6"],
                    ])
            ]),
            familyLess: try table(
                [
                    ["Q10", "Q100", "\"Hla Myint\"@en"], ["Q11", "Q100", "\"Hla Pe\"@en"],
                    ["Q12", "Q200", "\"Zorvak Alone\"@en"], ["Q13", "Q200", "\"Zorvak Other\"@en"],
                ]),
            givenLess: try table(
                [["Q20", "Q200", "\"Liu Ruoxi\"@en"], ["Q21", "Q200", "\"Ma Ruoxi, poet\"@en"]]),
            countries: try table([["Q100", "100", "10"], ["Q200", "100", "90"]]),
            titles: try table([["Q30", "\"Liu Cixin (writer)\"@en"]]),
            known: try table([["Q30", "40", "\"Liu Cixin\"@en"]]),
            wiktionary: ["Abakanowicz", "Strapac"]
        )
    }

    @Test
    internal func `D-470 well-known people's names come first, then the most borne`() throws {
        let names = try Self.names()
        // Hla is of a country whose family names Wikidata seldom has, Zorvak of one it covers;
        // Myint has one bearer, and Strapáč most of the bearers of its key.
        #expect(
            names.lines.map(\.spelling) == [
                "Cixin", "Liu", "Dieter", "Strapáč", "Wei", "Hla", "Ruoxi", "Abakanowicz",
            ])
        #expect(names.borne == ["dieter", "strapac", "wei"])
    }

    @Test
    internal func `D-470 a borne name is listed when its spelling is only something else`()
        async throws
    {
        let snapshot = try await DictionarySnapshot.read(
            url: Self.fixture, answered: [], exampleKeys: [])
        let word = try #require(
            snapshot.keys.subtracting(snapshot.nameKeys).sorted().first { key in
                key.count > 3 && key.allSatisfy(\.isLetter)
            })
        let name = try #require(snapshot.nameKeys.sorted().first { $0.allSatisfy(\.isLetter) })
        var filter = GapFilter(
            snapshot: snapshot,
            dictionary: try DictionaryReader(url: Self.fixture),
            accepted: AcceptedChunks(chunks: []),
            pending: []
        )
        filter.borneNames = [word, name, "zufkin"]
        #expect(try await filter.takes(GapLine(spelling: word), list: .worldNames))
        #expect(try await !filter.takes(GapLine(spelling: name), list: .worldNames))
        #expect(try await filter.takes(GapLine(spelling: "Zufkin"), list: .worldNames))
        #expect(try await !filter.takes(GapLine(spelling: "Zufkín"), list: .worldNames))
        // D-386: built from words the dictionary and the list have.
        #expect(try await !filter.takes(GapLine(spelling: "Zufkin-\(word)"), list: .worldNames))
        filter.borneNames = []
        let other = try #require(
            snapshot.keys.subtracting(snapshot.nameKeys).sorted().last { $0.allSatisfy(\.isLetter) }
        )
        #expect(try await !filter.takes(GapLine(spelling: other), list: .worldNames))
    }

    @Test
    internal func `REQ-ANS-3 a native form is in a script of a language with a name`() {
        #expect(
            Self.kept("Lisohor", Self.answer("Lisohor", #""written": "Лісогор", "lang": "uk""#))
                == ["uk Лісогор"])
        #expect(
            Self.kept("Lisohor", Self.answer("Lisohor", #""written": "ლისოგორ", "lang": "uk""#))
                == ["uk"])
        #expect(Self.kept("Nahua", Self.answer("Nahua", #""lang": "nah", "ipa": "ˈnawa""#)).isEmpty)
        #expect(Self.kept("Sato", Self.answer("Sato", #""lang": "ja""#)) == ["ja"])
    }

    @Test
    internal func `REQ-ANS-3 a Latin spelling is another way to write the line's name`() {
        #expect(
            Self.kept("Strapac", Self.answer("Strapac", #""written": "Strapáč", "lang": "sk""#))
                == ["sk Strapáč"])
        #expect(
            Self.kept("Strapac", Self.answer("Strapac", #""written": "Novák", "lang": "sk""#))
                == ["sk"])
    }

    @Test(
        arguments: [
            (#""written": "Hölder", "ipa": "ˈhœldɐ", "lang": "de""#, ["de"]),
            (#""written": "Мазур", "ipa": "ˈmazur(n)", "lang": "uk""#, ["uk Мазур"]),
            (#""written": "Hölder", "ipa": "h(n)", "lang": "de""#, ["de"]),
            (#""ipa": "ˈnawa", "lang": "nah""#, []),
        ])
    internal func `REQ-ANS-3 D-479 a faulty piece of a native form alone is left out`(
        native: String, forms: [String]
    ) throws {
        let line = GapLine(spelling: "Hoelder")
        let check = ChunkCheck(
            lines: [line],
            canaries: [],
            answers: [Self.answer("Hoelder", native)],
            list: .worldNames
        )
        let record = try #require(check.kept.first)
        #expect(check.failures == 0)
        #expect(record.pronunciations.first?.language.isAmericanEnglish == true)
        #expect(Self.kept("Hoelder", Self.answer("Hoelder", native)) == forms)
    }

    @Test
    internal func `REQ-ANS-3 an answer without a valid American form fails`() {
        let check = ChunkCheck(
            lines: [GapLine(spelling: "Sato")],
            canaries: [],
            answers: [
                #"{"spelling": "Sato", "kind": "name", "prons": [{"lang": "ja", "#
                    + #""label": "original"}]}"#
            ],
            list: .worldNames
        )
        #expect(check.failures == 1)
    }

    @Test
    internal func `REQ-IMP-5 D-470 a name from around the world is added and changes nothing`()
        throws
    {
        let word = try MergeFixture.word("cmudict", "spans", ["spænz"])
        let name = try MergeFixture.name("generated", "Spans", ["spɑns"])
        var merger = Merger(names: MergeFixture.names, wordRanks: [:])
        let plain = try merger.merge([word, name])
        #expect(plain.entries.map(\.entry.kind) == [.name])
        merger.reviewed.worldNames = AddedNames(spellings: ["Spans"])
        let entries = try merger.merge([word, name]).entries.map(\.entry)
        #expect(entries.map(\.kind) == [.word, .name])
        #expect(entries.map { $0.pronunciations.map(\.ipa) } == [["spænz"], ["spɑns"]])
        // The entry may be written without the accent that the answer has.
        let names = AddedNames(spellings: ["Gönna"])
        let entry = try SpellingReviewFixture.entry("Gonna", .name, [("ˈɡɝnə", ["generated"])])
        #expect(!names.contains(entry))
        #expect(names.written(as: ["Gonna"]).contains(entry))
    }

    @Test
    internal func `REQ-GEN-12 D-503 a name of the direct calls gets no second look`() throws {
        let name = try MergeFixture.name("generated", "Nasywa", ["nɑˈsiwə"])
        var merger = Merger(names: MergeFixture.names, wordRanks: [:])
        merger.reviewed.worldNames = AddedNames(spellings: ["Nasywa"])
        merger.reviewed.answers = SpellingAnswers([], seen: [])
        #expect(try merger.merge([name]).spellings.sayLines.map(\.subject) == ["Nasywa"])
        merger.reviewed.unreviewedKeys = ["nasywa"]
        let merged = try merger.merge([name])
        #expect(merged.spellings.sayLines.isEmpty)
        #expect(merged.entries.map(\.entry.spelling) == ["Nasywa"])
    }

    @Test
    internal func `REQ-MRG-12 D-470 an added name replaces the word of a longer name`() throws {
        let records = try [
            MergeFixture.specific(
                "generated", "Jacques Selosse", .brand, ["ˌʒɑk səˈlɔs"], context: ""),
            MergeFixture.name("generated", "selosse", ["səˈlɔs"]),
        ]
        var merger = Merger(names: MergeFixture.names, wordRanks: [:])
        merger.reviewed.worldNames = AddedNames(spellings: ["selosse"])
        merger.reviewed.answers = SpellingAnswers([], seen: [])
        let asked = try merger.merge(records)
        // The word's own question is answered first, as before the name came.
        let line = try #require(asked.spellings.sayLines.first { $0.subject == "Selosse" })
        merger.reviewed.answers = SpellingAnswers([], seen: [line.fingerprint])
        let merged = try merger.merge(records).entries.map(\.entry)
        let entries = merged.filter { $0.spelling == "Selosse" }
        #expect(entries.map(\.kind) == [.name])
    }

    @Test
    internal func `D-474 the AI's Chinese stands in simplified characters`() {
        #expect(
            Self.kept("Wei", Self.answer("Wei", #""written": "韋", "lang": "zh""#)) == ["zh 韦"])
        #expect(
            Self.kept("Takahashi", Self.answer("Takahashi", #""written": "高橋", "lang": "ja""#))
                == ["ja 高橋"])
    }

    @Test
    internal func `REQ-GEN-4 an answer to a name is a name`() {
        let word = Self.answer("Dieter", #""lang": "de""#, kind: "word")
        #expect(Self.kept("Dieter", word).isEmpty)
        #expect(Self.kept("Dieter", Self.answer("Dieter", #""lang": "de""#)) == ["de"])
    }

    @Test
    internal func `REQ-GEN-2 D-477 the canaries of world-names are those of its file`()
        async throws
    {
        let root = try GapsRunnerRunTests.root(words: [], places: [])
        try root.write(Data("Zufwina\nWorcester\n".utf8), to: PipelineConstants.namesPath)
        let snapshot = try await DictionarySnapshot.read(
            url: GapsRunnerRunTests.fixture, answered: [], exampleKeys: [])
        let names = (snapshot.canaries[.name] ?? []).map(\.line.spelling).prefix(5)
        #expect(names.count == 5)
        await #expect(throws: PipelineError.self) {
            // Without the file no name can be a canary.
            try await GapsRunnerRunTests.run(root, count: 9, headwords: nil)
        }
        try root.write(
            Data(names.map { $0 + "\n" }.joined().utf8), to: PipelineConstants.worldCanariesPath)
        #expect(
            GapsRunnerRunTests.written(
                try await GapsRunnerRunTests.run(root, count: 9, headwords: nil)) == [
                    "world-names-1"
                ])
        let chunk = PendingChunk(name: ChunkName(list: .worldNames, number: 1), root: root.url)
        #expect(Set(try chunk.canaries().map(\.line.spelling)) == Set(names))
        #expect(try chunk.lines().count == 6)
    }
}
