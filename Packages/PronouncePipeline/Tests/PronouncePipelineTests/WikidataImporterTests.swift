import Foundation
import PronounceKit
import Testing

@testable import PronouncePipeline

/// Tests of Wikidata's native spellings of names (`05` §3, D-474, D-475).
internal struct WikidataImporterTests {
    /// An answer of Wikidata's as a table.
    ///
    /// - Parameter rows: The rows, each cell as the service writes it but for an item, which is its
    ///   number.
    /// - Returns: The table.
    /// - Throws: `PipelineError` for a row of another length.
    internal static func table(_ rows: [[String]]) throws -> WikidataTable {
        let lines = rows.map { cells in
            cells.map { cell in
                cell.wholeMatch(of: /Q[0-9]+/) == nil
                    ? cell : "<http://www.wikidata.org/entity/\(cell)>"
            }
            .joined(separator: "\t")
        }
        let text = (["?a\t?b\t?c"] + lines).joined(separator: "\n") + "\n"
        return try WikidataTable(
            Data(text.utf8), file: "test", columns: try #require(rows.first).count)
    }

    /// The native spellings of names, each as its language, spelling, and traditional spelling.
    ///
    /// - Parameters:
    ///   - names: The names: an item, a label, and its bearers.
    ///   - native: The spellings: an item, a spelling with its tag, and the tag.
    ///   - languages: The languages the items name.
    ///   - countries: The bearers' countries.
    /// - Returns: The spellings, by name.
    /// - Throws: An error for a table that cannot be read.
    private static func forms(
        names: [[String]],
        native: [[String]],
        languages: [[String]] = [["Q0", "\"none\"@en"]],
        countries: [[String]] = [["Q0", "Q0", "0"]]
    ) throws -> [String: [String]] {
        let result = WikidataImporter.records(
            names: WikidataImporter.names(in: [try table(names)]),
            native: try table(native),
            languages: WikidataLanguage(
                named: try table(languages), countries: try table(countries))
        )
        #expect(result.records.isEmpty)
        let named = result.nativeNames.map { record in
            (
                record.spelling,
                record.pronunciations.map { form in
                    [form.language.code, form.written?.text, form.written?.traditional]
                        .compactMap(\.self).joined(separator: " ")
                }
            )
        }
        return Dictionary(uniqueKeysWithValues: named)
    }

    @Test
    internal func `D-474 the three most borne spellings stand, each of a tenth of the bearers`()
        throws
    {
        let forms = try Self.forms(
            names: [
                ["Q1", "\"Wei\"@en", "500"], ["Q2", "\"Wei\"@en", "300"],
                ["Q3", "\"Wei\"@en", "200"], ["Q4", "\"Wei\"@en", "150"],
                ["Q5", "\"Tan\"@en", "95"], ["Q6", "\"Tan\"@en", "5"],
            ],
            native: [
                ["Q1", "\"魏\"@zh", "zh"], ["Q2", "\"韋\"@zh-hant", "zh-hant"],
                ["Q2", "\"韦\"@zh-hans", "zh-hans"], ["Q3", "\"伟\"@zh", "zh"],
                ["Q4", "\"卫\"@zh", "zh"], ["Q5", "\"谭\"@zh", "zh"], ["Q6", "\"覃\"@zh", "zh"],
            ]
        )
        #expect(forms["Wei"] == ["zh 魏", "zh 韦 韋", "zh 伟"])
        #expect(forms["Tan"] == ["zh 谭"])
    }

    @Test
    internal func `D-474 a Japanese name stays as Japan writes it, without its reading`() throws {
        let forms = try Self.forms(
            names: [["Q1", "\"Takahashi\"@en", "9"], ["Q1", "\"Takahashi\"@mul", "9"]],
            native: [
                ["Q1", "\"高橋\"@ja", "ja"], ["Q1", "\"たかはし\"@ja-hira", "ja-hira"],
            ])
        #expect(forms == ["Takahashi": ["ja 高橋"]])
    }

    @Test
    internal func `D-475 a spelling without a language takes its item's, script's, or bearers'`()
        throws
    {
        let forms = try Self.forms(
            names: [
                ["Q1", "\"Lisohor\"@mul", "5"], ["Q2", "\"Beridze\"@en", "5"],
                ["Q3", "\"Ivanov\"@en", "5"], ["Q4", "\"Petrov\"@en", "5"],
            ],
            native: [
                ["Q1", "\"Лісогор\"@mul", "mul"], ["Q2", "\"ბერიძე\"@mul", "mul"],
                ["Q3", "\"Иванов\"@mul", "mul"], ["Q4", "\"Петров\"@mul", "mul"],
            ],
            languages: [["Q1", "\"Ukrainian\"@en"]],
            countries: [["Q3", "Q219", "3"], ["Q3", "Q159", "2"]]
        )
        // Petrov's bearers have no country here, so nothing says which language it is.
        #expect(
            forms == ["Lisohor": ["uk Лісогор"], "Beridze": ["ka ბერიძე"], "Ivanov": ["bg Иванов"]])
    }

    @Test
    internal func `REQ-IMP-2 a spelling in no script of its language is rejected`() throws {
        let result = WikidataImporter.records(
            names: WikidataImporter.names(in: [try Self.table([["Q1", "\"Saroyan\"@en", "2"]])]),
            native: try Self.table([
                ["Q1", "\"Сароян\"@hy", "hy"], ["Q1", "\"Saroyan\"@fr", "fr"],
            ]),
            languages: WikidataLanguage(
                named: try Self.table([["Q0", "\"none\"@en"]]),
                countries: try Self.table([["Q0", "Q0", "0"]]))
        )
        #expect(result.nativeNames.isEmpty)
        #expect(result.rejects.map(\.reason) == [.otherScript("hy")])
    }

    @Test(arguments: ["اکبر", "احمدی", "گ", "چ", "پ", "ژ"])
    internal func `REQ-ENT-10 a letter of Persian or Urdu alone is not Arabic`(_ text: String)
        throws
    {
        let native = [["Q1", "\"\(text)\"@ar", "ar"], ["Q1", "\"\(text)\"@fa", "fa"]]
        let forms = try Self.forms(names: [["Q1", "\"Akbar\"@en", "2"]], native: native)
        #expect(forms == ["Akbar": ["fa \(text)"]])
        #expect(
            try Self.forms(
                names: [["Q1", "\"Akbar\"@en", "2"]], native: [["Q1", "\"أكبر\"@ar", "ar"]])
                == ["Akbar": ["ar أكبر"]])
    }

    @Test
    internal func `REQ-ANS-3 a language's scripts are those it is written in`() throws {
        let scripts = { (code: String) in
            WritingScript.scripts(of: try #require(LanguageTag(code)))
        }
        #expect(try scripts("ja") == ["Hani", "Hira", "Kana"])
        #expect(try scripts("sh").isSuperset(of: ["Cyrl", "Latn"]))
        #expect(try scripts("pl") == ["Latn"])
        #expect(try scripts("ur") == ["Arab"])
        #expect(WritingScript.isWritten("Брно ", in: ["Cyrl"]))
        #expect(!WritingScript.isWritten("Бrno", in: ["Cyrl"]))
        #expect(!WritingScript.isWritten("12", in: ["Latn"]))
    }

    @Test
    internal func `REQ-SRC-1 an answer of another shape is an error`() {
        #expect(throws: PipelineError.self) {
            try Self.table([["Q1", "\"Wei\"@en", "2"], ["Q1", "\"Wei\"@en"]])
        }
        #expect(throws: PipelineError.self) {
            try WikidataTable(Data("?a\t?b\n".utf8), file: "test", columns: 2)
        }
    }
}
