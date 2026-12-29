import PronounceKit
import PronounceStore
import Testing

@testable import PronouncePipeline

/// Tests of the people whom the app has under two spellings (REQ-MRG-15, D-523).
internal struct SamePeopleTests {
    /// The table's text.
    ///
    /// - Parameter rows: The rows, their cells separated by a bar.
    /// - Returns: The text, with the header.
    private static func table(_ rows: [String]) -> String {
        (["name|app|reason"] + rows).map { $0.replacing("|", with: "\t") + "\n" }.joined()
    }

    /// Merges records with a table.
    ///
    /// - Parameters:
    ///   - rows: The table's rows, as `table(_:)` takes them.
    ///   - records: The records.
    /// - Returns: The merge's result.
    /// - Throws: An error for a broken row or record.
    private static func merged(_ rows: [String], _ records: [SourcedRecord]) throws -> MergeResult {
        var merger = Merger(names: MergeFixture.names, wordRanks: [:])
        merger.evidence.knownPeople = [ExactText("sergey lavrov")]
        merger.samePeople = SamePeopleStep(
            people: try SamePeople.read(table(rows), file: "same"),
            facts: [
                ExactText("Sergey Lavrov"): KnownPerson(
                    name: "Sergey Lavrov",
                    label: "Sergey Lavrov",
                    about: "Russian diplomat",
                    countries: [],
                    articles: 102,
                    area: .other
                )
            ])
        return try merger.merge(records)
    }

    /// The AI's answer for Sergey Lavrov, with his name in Russian.
    ///
    /// - Returns: The record.
    /// - Throws: `RecordError` for a broken rule.
    private static func answer() throws -> SourcedRecord {
        MergeFixture.make(
            "generated",
            try Record(
                spelling: "Sergey Lavrov",
                kind: .person,
                pronunciations: [
                    RecordPronunciation(ipa: "ˈsɛɹɡeɪ ˈlævɹɑv"),
                    RecordPronunciation(
                        ipa: "",
                        language: try #require(LanguageTag("ru")),
                        label: .original,
                        written: NativeSpelling("Сергей Лавров")
                    ),
                ],
                context: "Sergey Lavrov"))
    }

    /// A guide's record of a whole name.
    ///
    /// - Parameters:
    ///   - source: The guide.
    ///   - name: The name.
    ///   - ipa: Its sound.
    /// - Returns: The record.
    /// - Throws: `RecordError` for a broken rule.
    private static func guide(_ source: String, _ name: String, _ ipa: String) throws
        -> SourcedRecord
    {
        try MergeFixture.specific(source, name, .person, [ipa], context: name)
    }

    @Test
    internal func `REQ-MRG-15 a guide's person and the AI's are one card, found by both`() throws {
        let surname = try MergeFixture.specific(
            "voa", "Lavrov", .person, ["ˈlævɹɔf"], context: "Sergey Lavrov")
        let result = try Self.merged(
            ["Sergey Lavrov|Sergei Lavrov|guide"],
            [
                try Self.guide("voa", "Sergei Lavrov", "sɚˈɡeɪ lɑvˈɹɔf"), try Self.answer(),
                surname,
            ])
        let people = result.entries.filter { $0.entry.kind == .person }
        #expect(Set(people.map(\.entry.spelling)) == ["Sergey Lavrov", "Lavrov"])
        let lavrov = try #require(people.first { $0.entry.spelling == "Sergey Lavrov" })
        #expect(lavrov.keys == ["sergeylavrov", "sergeilavrov"])
        #expect(lavrov.entry.context == "Sergey Lavrov")
        #expect(lavrov.entry.detail == "Russian diplomat")
        #expect(!lavrov.entry.isDetailFromAI)
        // The guide's sound alone, then his name in Russian.
        #expect(lavrov.entry.pronunciations.map(\.ipa) == ["sɚˈɡeɪ lɑvˈɹɔf", ""])
        #expect(lavrov.entry.pronunciations.last?.written?.text == "Сергей Лавров")
        let rows = Dictionary(uniqueKeysWithValues: result.searchKeys.map { ($0.key, $0) })
        #expect(rows["sergeylavrov"]?.isListed == true)
        #expect(rows["sergeilavrov"]?.display == "Sergey Lavrov")
    }

    @Test
    internal func `REQ-MRG-15 two spellings of guides give one card with both sounds`() throws {
        let result = try Self.merged(
            [
                "Amr Moussa|Amre Moussa|guide", "Amr Moussa|Amr Mousa|guide",
            ],
            [
                try Self.guide("sayhow", "Amre Moussa", "ˈɑmɹeɪ ˈmusɑ"),
                try Self.guide("voa", "Amr Mousa", "ˈɑmɹ ˈmusɑ"),
            ])
        let people = result.entries.filter { $0.entry.kind == .person }
        #expect(people.map(\.entry.spelling) == ["Amr Moussa"])
        #expect(people.first?.entry.pronunciations.map(\.ipa) == ["ˈɑmɹeɪ ˈmusɑ", "ˈɑmɹ ˈmusɑ"])
        #expect(people.first?.entry.pronunciations.map(\.label) == [.common, .also])
        #expect(people.first.map { Set($0.keys) } == ["amrmoussa", "amremoussa", "amrmousa"])
    }

    @Test
    internal func `REQ-MRG-15 a person under the article's title is found under both names`()
        throws
    {
        let result = try Self.merged(
            ["Fyodor Dostoyevsky|Fyodor Dostoevsky|title"],
            [
                try MergeFixture.specific(
                    "wikipedia",
                    "Dostoevsky",
                    .person,
                    ["ˌdɑstəˈjɛfski"],
                    context: "Fyodor Dostoevsky"
                )
            ])
        let entry = try #require(MergeFixture.entry(result, "Dostoevsky", .person))
        #expect(entry.context == "Fyodor Dostoevsky")
        let row = try #require(result.searchKeys.first { $0.key == "fyodordostoyevsky" })
        #expect(row.display == "Fyodor Dostoevsky")
        #expect(!row.isListed)
    }

    @Test(arguments: ["guide", "title"])
    internal func `REQ-MRG-15 a row that names no entry stops the build`(reason: String) throws {
        #expect {
            try Self.merged(["Sergey Lavrov|Sergei Lavrov|\(reason)"], [try Self.answer()])
        } throws: { error in
            guard case PipelineError.invalidRecord(_, let line, _) = error else {
                return false
            }
            return line == 2
        }
    }

    @Test(arguments: [
        ["Sergey Lavrov|Sergei Lavrov"], ["Sergey Lavrov|Sergei Lavrov|other"],
        ["|Sergei Lavrov|guide"], ["Sergey Lavrov||title"],
        ["Sergey Lavrov|Sergei Lavrov|guide", "Sergey Ivanov|Sergei Lavrov|guide"],
    ])
    internal func `D-523 a broken row of the table fails with its line`(rows: [String]) {
        #expect(throws: PipelineError.self) {
            try SamePeople.read(Self.table(rows), file: "same")
        }
        #expect(throws: PipelineError.self) { try SamePeople.read("a\tb\n", file: "same") }
    }
}
