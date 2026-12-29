import Foundation
import PronounceKit
import Testing

@testable import PronounceStore

/// Tests of the rare names gathered in a file of their own (REQ-DB-7, REQ-DB-11).
@Suite(.temporaryFolder)
internal struct RareNameFileTests {
    /// The source of the AI answers.
    private static let generated = DictionarySource(
        code: .generated,
        name: "AI",
        rank: 20,
        license: "CC-BY-SA-4.0",
        url: "https://example.org",
        version: "1",
        credit: "AI"
    )

    /// A name that only the AI gives, with a Korean form.
    ///
    /// - Parameter spelling: The name.
    /// - Returns: The entry.
    /// - Throws: `EntryError` for a broken rule.
    private static func name(_ spelling: String) throws -> Entry {
        try Entry(
            spelling: spelling,
            kind: .name,
            pronunciations: [
                Pronunciation(
                    ipa: "ˈhɑnə",
                    language: .americanEnglish,
                    label: .aiAnswer,
                    sources: [.generated],
                    confidence: 0.9,
                    reviewed: false
                ),
                Pronunciation(
                    ipa: "",
                    language: try #require(LanguageTag("ko")),
                    label: .original,
                    sources: [.generated],
                    confidence: 0.9,
                    reviewed: false,
                    written: NativeSpelling("한아")
                ),
            ],
            detail: nil)
    }

    /// Entries with their rows, one key each.
    ///
    /// - Parameters:
    ///   - spellings: The names.
    ///   - first: The first one's `sort`.
    ///   - listed: Those that the key list has.
    /// - Returns: The entries and the rows.
    /// - Throws: `EntryError` for a broken rule.
    private static func names(_ spellings: [String], from first: Int, listed: Set<String> = [])
        throws -> (entries: [IndexedEntry], rows: [SearchKeyRow])
    {
        let entries = try spellings.enumerated().map { place, spelling in
            IndexedEntry(
                entry: try name(spelling),
                sort: first + place,
                keys: [SpellingKeys.searchKey(spelling)])
        }
        let rows = spellings.map { spelling in
            SearchKeyRow(
                key: SpellingKeys.searchKey(spelling),
                popularity: 1,
                display: spelling,
                isListed: listed.contains(spelling)
            )
        }
        return (entries, rows)
    }

    /// Writes a dictionary of names.
    ///
    /// - Parameters:
    ///   - spellings: The names among the entries.
    ///   - listed: Those that the key list has, which get an entry.
    ///   - gathered: The file of the others.
    /// - Returns: Where it is.
    /// - Throws: An error if writing fails.
    private static func written(
        _ spellings: [String], listed: Set<String>, gathered: URL? = nil
    ) throws -> URL {
        let (entries, rows) = try names(spellings, from: 0, listed: listed)
        var contents = DictionaryContents(
            dataVersion: SampleDictionary.dataVersion,
            sources: [generated],
            entries: entries,
            searchKeys: rows
        )
        contents.rareNames = gathered
        let url = try SampleDictionary.newURL()
        try DictionaryWriter.write(contents, to: url)
        #expect(try DictionaryCheck.problems(in: url).isEmpty)
        return url
    }

    @Test
    internal func `REQ-DB-7 names gathered in batches give the same bytes as those among entries`()
        throws
    {
        let listed: Set<String> = ["Hana", "Maro"]
        let whole = try Self.written(["Aria", "Hana", "Ilbo", "Maro", "Zumi"], listed: listed)
        let file = try RareNameFile(creating: try SampleDictionary.newURL())
        for batch in [["Zumi"], ["Ilbo", "Aria"]] {
            let (entries, rows) = try Self.names(batch, from: 0)
            #expect(try file.add(entries, searchKeys: rows).isEmpty)
        }
        try file.close()
        let parted = try Self.written(["Hana", "Maro"], listed: listed, gathered: file.url)
        #expect(try DictionaryCheck.firstDifference(between: whole, and: parted) == nil)
        #expect(try Data(contentsOf: whole) == Data(contentsOf: parted))
    }

    @Test
    internal func `REQ-DB-11 a batch with a name that no row holds is given back and not added`()
        throws
    {
        let file = try RareNameFile(creating: try SampleDictionary.newURL())
        let (entries, rows) = try Self.names(["Aria", "Hana"], from: 0, listed: ["Hana"])
        #expect(try file.add(entries, searchKeys: rows).map(\.entry.spelling) == ["Hana"])
        #expect(try file.add([entries[0]], searchKeys: [rows[0]]).isEmpty)
        // It is there only now: a second time is a fault.
        #expect(throws: DictionaryWriteError.self) {
            try file.add([entries[0]], searchKeys: [rows[0]])
        }
        #expect(throws: DictionaryWriteError.fileExists(file.url.path)) {
            try RareNameFile(creating: file.url)
        }
    }

    @Test(arguments: [Set<String>(), ["Aria"]])
    internal func `REQ-DB-11 a gathered name whose key the dictionary has stops the writer`(
        listed: Set<String>
    ) throws {
        let file = try RareNameFile(creating: try SampleDictionary.newURL())
        let (entries, rows) = try Self.names(["Aria"], from: 0)
        #expect(try file.add(entries, searchKeys: rows).isEmpty)
        try file.close()
        #expect(throws: DictionaryWriteError.searchKeysDoNotMatch("aria")) {
            try Self.written(["Aria", "Hana"], listed: listed, gathered: file.url)
        }
    }
}
