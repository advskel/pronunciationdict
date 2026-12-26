import Foundation
import PronounceKit
import PronounceStore
import Testing

@testable import PronouncePipeline

/// Tests of the list of names the dictionary lacks (D-494, D-496, REQ-GEN-15).
internal struct MissingNamesTests {
    /// The countries of the test's West.
    private static let world = WorldCountries(text: "US\tUnited States\nEC\tEcuador\n-\tPrussia\n")

    /// A tally of rows as the tables have them.
    ///
    /// - Parameter rows: The rows, with a bar for a tab.
    /// - Returns: The tally.
    /// - Throws: `PipelineError` for a broken row.
    private static func tally(_ rows: [String]) throws -> NameTally {
        var tally = NameTally()
        for row in rows {
            try tally.add(row: Substring(row.replacing("|", with: "\t")), file: "names.tsv")
        }
        return tally
    }

    /// A listed key of a common word.
    ///
    /// - Parameter key: The key.
    /// - Returns: The row.
    private static func row(_ key: String) -> SearchKeyRow {
        SearchKeyRow(key: key, popularity: 110, display: key, isListed: true)
    }

    @Test
    internal func `REQ-GEN-15 the known come first, then the shared, and the West after all`()
        throws
    {
        let names = MissingNames(
            tables: [
                try Self.tally([
                    "Verdezoto|40|EC:30,US:5", "Nasywa|31|ID:30",
                    "Khwarizmi|2|statelessness:9,IR:1,UZ:1|44|0",
                    "Abuzuluf|1|PS:1", "Peabodi|1|US:1|3|0", "Zzyzzak|1|", "Smith|900|US:900",
                ]),
                try Self.tally(["Nasywa|4|ID:4", "nasywa|9|MY:9", "Margatet|1|", "Margaret|300|"]),
            ],
            japanese: ["yamukai", "sato"],
            rows: ["smith", "sato", "margaret"].map(Self.row)
        )
        let (asked, left) = names.toAsk(world: Self.world)
        #expect(
            asked.map(\.spelling) == [
                "Khwarizmi", "Nasywa", "Abuzuluf", "Zzyzzak", "Yamukai", "Peabodi", "Verdezoto",
            ])
        #expect(asked.first?.mainCountries == ["IR", "UZ"])
        #expect(asked.last?.mainCountries == ["EC"])
        #expect(left == [.slip: 1])
    }

    @Test
    internal func `REQ-GEN-15 a name in pinyin is left to the table, but not one of elsewhere`()
        throws
    {
        let rows = ["Xiangzhuo|3|CN:3", "Zhaoxu|2|VN:2"]
        let names = MissingNames(tables: [try Self.tally(rows)], japanese: [], rows: [])
        let (asked, left) = names.toAsk(world: Self.world)
        #expect(asked.map(\.spelling) == ["Zhaoxu"])
        #expect(left == [.pinyin: 1])
    }

    @Test(arguments: [
        ("SchrderMayra", NameFault.capitalInside), ("Soboci\u{C5}ski", .brokenText),
        ("Shin\u{E2}\u{80}\u{99}Ichi", .brokenText), ("Ch\u{FFFD}vez", .brokenText),
        ("Lu\u{E0}\u{AD}sa", .brokenText), ("Johann|Hans", .brokenText),
        ("D\u{E2}Hoore", .brokenText), ("Bnrsl", .noVowel), ("Annna", .letterThrice),
        ("Иван", .script), ("Ab", .short), (String(repeating: "abc", count: 9), .long),
        ("McDonald", nil), ("AbdulAziz", nil), ("O'Brien", nil), ("Nguyễn", nil), ("Ágnes", nil),
    ])
    internal func `REQ-GEN-15 a spelling that no name has is not asked`(
        spelling: String, fault: NameFault?
    ) {
        #expect(NameFault.fault(of: spelling, key: SpellingKeys.searchKey(spelling)) == fault)
    }

    @Test
    internal func `REQ-GEN-15 a slip is one that fingers make, the first letter right`() {
        let slips = LetterSlips.of("hans")
        #expect(slips.isSuperset(of: ["hasn", "han", "hhans", "hana", "hens", "hajs"]))
        #expect(slips.isDisjoint(with: ["hans", "jans", "ans", "hats", "hanns1"]))
    }

    @Test(arguments: [
        ("やむかい", "yamukai"), ("サトウ", "sato"), ("ゆうき", "yuki"), ("はっとり", "hattori"),
        ("しゅんいち", "shunichi"), ("きょうこ", "kyoko"), ("いっちょう", "itcho"), ("山", nil),
    ])
    internal func `D-496 a Japanese name is written in Latin letters as passports write it`(
        kana: String, letters: String?
    ) {
        #expect(KanaReading.letters(of: kana) == letters)
    }

    @Test
    internal func `D-496 only names of people with characters are taken from JMnedict`() throws {
        let entry = { (keb: String?, reb: String, kind: String) in
            "<entry>\n" + (keb.map { "<k_ele>\n<keb>\($0)</keb>\n</k_ele>\n" } ?? "")
                + "<reb>\(reb)</reb>\n<name_type>&\(kind);</name_type>\n</entry>\n"
        }
        let text =
            entry("矢向", "やむかい", "surname") + entry("谷向", "やむかい", "surname")
            + entry(nil, "アーロン", "given") + entry("八向", "やむかい", "unclass")
            + entry("東京", "とうきょう", "place")
        let root = try TemporaryRoot()
        let url = root.url.appendingPathComponent("names.gz")
        try GzipWriter.gzip(Data(text.utf8)).write(to: url)
        let names = try JapaneseNames(url: url, path: "names.gz")
        #expect(names.characters == ["yamukai": ["矢向", "谷向"]])
        // Characters that JMnedict lacks for the name give way to its first; others stay.
        for (written, kept) in [("山向", "矢向"), ("谷向", "谷向")] {
            let japanese = try #require(LanguageTag("ja"))
            let record = try Record(
                spelling: "Yamukai",
                kind: .name,
                pronunciations: [
                    RecordPronunciation(ipa: "jɑmuˈkaɪ"),
                    RecordPronunciation(
                        ipa: "jamɯkai", language: japanese, written: NativeSpelling(written)),
                ]
            )
            let corrected = names.corrected(record)
            #expect(JapaneseNames.isWritten(record))
            #expect(corrected.pronunciations.last?.written?.text == kept)
        }
    }
}
