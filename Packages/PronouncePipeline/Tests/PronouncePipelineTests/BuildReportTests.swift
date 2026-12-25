import PronounceKit
import Testing

@testable import PronouncePipeline

/// Tests of the text of the build's report (REQ-OUT-2, REQ-IMP-2, REQ-MRG-10, R1-37, R1-51, R1-52,
/// R1-54).
internal struct BuildReportTests {
    /// A source's or a list's figures.
    ///
    /// - Parameters:
    ///   - code: The code.
    ///   - rejects: The reasons of its rejected rows.
    ///   - nullsSkipped: How many null values it skipped.
    /// - Returns: The figures, with two more rows read than rejected.
    private static func stats(
        _ code: String, rejects: [RejectReason] = [], nullsSkipped: Int = 0
    ) -> SourceStats {
        SourceStats(
            code: code,
            rowsRead: rejects.count + 2,
            recordsWritten: 2,
            rejects: rejects.map { RejectedRow(location: "row", reason: $0, text: "text") },
            nullsSkipped: nullsSkipped
        )
    }

    /// The report of a merge.
    ///
    /// - Parameters:
    ///   - records: The records to merge.
    ///   - sources: What each source gave.
    ///   - nameLists: What each name list gave.
    ///   - wordRanks: Word frequency ranks by search key.
    /// - Returns: The report's text.
    /// - Throws: `PipelineError` when the merge fails.
    private static func report(
        _ records: [SourcedRecord],
        sources: [SourceStats] = [],
        nameLists: [SourceStats] = [],
        wordRanks: [String: Int] = [:]
    ) throws -> String {
        let merged = try MergeFixture.merge(records, wordRanks: wordRanks)
        return BuildReport(
            dataVersion: "2026-12-15",
            sources: sources,
            nameLists: nameLists,
            merged: merged,
            disagreements: Disagreements(entries: merged.entries),
            coverage: CoverageTable(records: records, entries: merged.entries),
            lists: []
        )
        .markdown
    }

    @Test
    internal func `REQ-OUT-2 the report counts rejections by reason and by symbol (R1-52)`() throws
    {
        let symbol = RejectReason.notation(.unreadableSymbol("ʘ"))
        let report = try Self.report(
            [], sources: [Self.stats("cmudict", rejects: [symbol, .malformedRow, symbol])])
        #expect(report.contains("| cmudict | 5 | 2 | 3 |"))
        #expect(report.contains("- cmudict: \(symbol.description): 2\n- cmudict: malformed row: 1"))
        #expect(report.contains("### Rejections by unreadable symbol\n\n- cmudict: ʘ: 2\n"))
    }

    @Test
    internal func `REQ-MRG-13 the report counts the native forms left out by reason`() throws {
        var merged = try MergeFixture.merge([])
        merged.nativesLeftOut.ofOtherOrigin = 5
        merged.nativesLeftOut.overruled = 3
        merged.nativesLeftOut.overLimit = 2
        let report = BuildReport(
            dataVersion: "1",
            sources: [],
            nameLists: [],
            merged: merged,
            disagreements: Disagreements(entries: []),
            coverage: CoverageTable(records: [], entries: []),
            lists: []
        )
        .markdown
        #expect(
            report.contains(
                "does not name (D-475) 5; of the AI's, a source saying otherwise, 3; "
                    + "over the limits of a name (D-474) 2."))
    }

    @Test
    internal func `REQ-REV-14 the report says what the review did and how far the sounds are`()
        throws
    {
        var merged = try MergeFixture.merge([])
        merged.spellings.counts.covered = 3
        merged.spellings.counts.made = ["orders": 2]
        merged.spellings.counts.refused = 1
        for (word, reviewers) in [("one", "wʌn"), ("two", "ˈhɛdˌlaɪt"), ("six", "wʌn")] {
            let entry = try SpellingReviewFixture.entry(word, .word, [("wʌn", ["cmudict"])])
            let spelling = SpellingReviewFixture.spelling([entry])
            var answer = SpellingAnswer(key: word, fingerprint: spelling.group.fingerprint)
            answer.ipa = reviewers
            merged.spellings.measure.add(spelling, answer: answer)
            for doubt in spelling.doubts(by: answer) {
                merged.spellings.measure.list(doubt, fate: .changed)
            }
        }
        let report = BuildReport(
            dataVersion: "1",
            sources: [],
            nameLists: [],
            merged: merged,
            disagreements: Disagreements(entries: []),
            coverage: CoverageTable(records: [], entries: []),
            lists: []
        )
        .markdown
        #expect(report.contains("accepted answer: 3;"))
        #expect(report.contains("- Changes made, orders: 2\n"))
        #expect(report.contains("turned down: 1;"))
        #expect(report.contains("| all | 3 | 66.7% | 0.0% | 0.0% | 33.3% |"))
        #expect(report.contains("lists the 1 doubtful, with what became of each"))
        #expect(report.contains("1 changed, 0 not asked, 0 right, 0 unsettled, 0 waiting."))
    }

    @Test
    internal func `REQ-IMP-2 the report counts each name list's rejected rows (R1-51)`() throws {
        let report = try Self.report(
            [],
            nameLists: [
                Self.stats("census_last_names", rejects: [.malformedRow]),
                Self.stats("census_first_names"),
            ])
        #expect(
            report.contains(
                "| List | Rows read | Names read | Rejected |\n|---|---|---|---|\n"
                    + "| census_last_names | 3 | 2 | 1 |\n| census_first_names | 2 | 2 | 0 |\n"))
        #expect(report.contains("- census_last_names: malformed row: 1"))
    }

    @Test
    internal func `REQ-OUT-2 the report names the null values each source skipped (R1-37)`() throws
    {
        let line = "Null values skipped, which are not rows rejected (`05` §3): "
        let none = try Self.report([], sources: [Self.stats("cmudict")])
        #expect(none.contains(line + "none.\n"))
        let some = try Self.report(
            [],
            sources: [
                Self.stats("misaki_gold", nullsSkipped: 67), Self.stats("misaki_silver"),
                Self.stats("cmudict", nullsSkipped: 1),
            ])
        #expect(some.contains(line + "misaki_gold 67, cmudict 1.\n"))
    }

    @Test
    internal func `P-ENT-1 the report lists the kinds in display order (R1-54)`() throws {
        let report = try Self.report([
            try MergeFixture.word("misaki_gold", "lead", ["lid"]),
            try MergeFixture.specific("wikipedia", "Koch", .language, ["kɑtʃ"], context: "Koch"),
        ])
        #expect(
            report.contains(
                "### Entries by kind\n\n- word: 1\n- name: 0\n- place: 0\n- person: 0\n"
                    + "- brand: 0\n- organization: 0\n- fiction: 0\n- myth: 0\n- title: 0\n"
                    + "- medicine: 0\n- science: 0\n- language: 1\n- topic: 0\n"))
    }

    @Test
    internal func `REQ-OUT-2 the report counts disagreements by pair and lists the 100 (R1-52)`()
        throws
    {
        // 105 words on which Misaki gold and CMUdict disagree; the last is the most popular.
        let spellings = (100...204).map { "w\($0)" }
        let records = try spellings.flatMap { spelling in
            [
                try MergeFixture.word("misaki_gold", spelling, ["ˈɑbi"]),
                try MergeFixture.word("cmudict", spelling, ["ˈɑbə"]),
            ]
        }
        let report = try Self.report(records, wordRanks: ["w204": 1])
        #expect(report.contains("105 entries; all of them are in `data/out/disagreements.tsv`."))
        #expect(report.contains("- misaki first, cmu lacking: 105\n"))
        let rows = report.split(separator: "\n").filter { $0.hasPrefix("| w") }
        #expect(rows.count == 100)
        #expect(rows.first == "| w204 | word |  | ˈɑbi (misaki_gold); ˈɑbə (cmudict) |")
        #expect(rows.dropFirst().first?.hasPrefix("| w100 |") == true)
        #expect(rows.last?.hasPrefix("| w198 |") == true)
    }

    @Test
    internal func `REQ-OUT-2 the report lists every drop with each source it came from`() throws {
        let records = [
            try MergeFixture.word("wiktionary", "gnocchi", ["ˈnjoʊki", "ɡəˈnɑktʃi"]),
            try MergeFixture.word("moby", "gnocchi", ["ɡɪˈnɑktʃi"]),
            try MergeFixture.word("moby", "Gerhard Jahn", ["ˈjɑn ɡhɛɹhɑɹt"]),
            try MergeFixture.word("misaki_gold", "sob", ["sɑb"]),
            try MergeFixture.word("wiktionary", "SOB", ["ˌɛsoʊˈbi"]),
        ]
        let rows = [
            ["gnocchi", "word", "", "en-US", "ɡəˈnɑktʃi", "wiktionary"],
            ["Gerhard Jahn", "word", "", "en-US", "ˈjɑn ɡhɛɹhɑɹt", "moby"],
        ]
        let merged = try MergeFixture.merge(records, dropping: rows)
        let report = BuildReport(
            dataVersion: "2026-12-16.2",
            sources: [],
            nameLists: [],
            merged: merged,
            disagreements: Disagreements(entries: merged.entries),
            coverage: CoverageTable(records: records, entries: merged.entries),
            lists: []
        )
        .markdown
        #expect(report.hasPrefix("# Build report\n\nData version 2026-12-16.2: 3 entries, "))
        #expect(
            report.contains(
                "### Pronunciations removed by the drop list (REQ-MRG-10, D-188)\n\n"
                    + "2 rows of `data/drops.tsv`.\n\n"))
        let evidence = "wrong in its source | https://example.org/page#L1 |"
        #expect(
            report.contains(
                "| Gerhard Jahn | word |  | en-US | ˈjɑn ɡhɛɹhɑɹt | moby | "
                    + "not made: nothing was left | \(evidence)\n"
                    + "| gnocchi | word |  | en-US | ɡəˈnɑktʃi, ɡɪˈnɑktʃi | wiktionary, moby | "
                    + "kept | \(evidence)\n"))
        #expect(
            report.contains(
                "sharing no American pronunciation with it: in capitals only (D-189) 1; with "
                    + "accents (D-227) 0.\n"))
        // A build that drops nothing says so and has no table.
        let none = try Self.report(records)
        #expect(none.contains("0 rows of `data/drops.tsv`.\n"))
        #expect(!none.contains("| Spelling | Kind | Context | Language | Removed |"))
    }

    @Test
    internal func `D-352 an AI place answer in a sourced place's context is left out`() throws {
        let records = [
            try MergeFixture.specific(
                "wikipedia", "Melle", .place, ["ˈmɛli"], context: "New Melle, Missouri"),
            try MergeFixture.specific(
                "generated", "New Melle", .place, ["ˌnu ˈmɛl"], context: "New Melle, Missouri"),
            try MergeFixture.specific(
                "generated", "Melle", .place, ["mɛl"], context: "New Melle, Missouri"),
            // Another context, or a word, is kept.
            try MergeFixture.specific(
                "generated", "New Melle", .place, ["ˌnu ˈmɛl"], context: "New Melle, Iowa"),
            try MergeFixture.word("generated", "melle", ["mɛl"]),
        ]
        let merged = try MergeFixture.merge(records)
        #expect(merged.generatedPlacesLeftOut == 2)
        let melle = merged.entries.map(\.entry).filter { $0.context == "New Melle, Missouri" }
        #expect(melle.map(\.spelling) == ["Melle"])
        #expect(melle.first?.pronunciations.map(\.ipa) == ["ˈmɛli"])
        #expect(merged.entries.contains { $0.entry.context == "New Melle, Iowa" })
        #expect(
            try Self.report(records).contains(
                "AI place answers left out, a place record from another source having their "
                    + "context (D-352): 2."))
    }

    @Test
    internal func `D-366 the report counts AI answers whose consonants differ from a full name's`()
        throws
    {
        let person = { (name: String, ipa: String) in
            try MergeFixture.specific("wikipedia", name, .person, [ipa], context: name)
        }
        let records = [
            try person("Laura Branigan", "ˈlɔɹə ˈbɹænɪɡən"),
            try person("Paul Kagame", "ˈpɔl kəˈɡɑmeɪ"),
            try person("Ed Ng", "ˈɛd ˈɪŋ"),
            // The same consonants with other vowels and stress agree; other consonants do not.
            try MergeFixture.name("generated", "Branigan", ["ˈbɹænɪɡæn"]),
            try MergeFixture.name("generated", "Kagame", ["kəˈdʒɑmi"]),
            // A key of two letters, and a name no full name holds, are not compared.
            try MergeFixture.name("generated", "Ng", ["ɛn"]),
            try MergeFixture.name("generated", "Smithers", ["ˈsmɪðɚz"]),
            // A sourced pronunciation of the one word is not an AI answer.
            try MergeFixture.name("wikipedia", "Laura", ["ˈlɔɹə"]),
        ]
        let check = InsideNameCheck(entries: try MergeFixture.merge(records).entries.map(\.entry))
        #expect(check.compared == 2 && check.differing == 1)
        #expect(
            try Self.report(records).contains(
                "inside a sourced entry of several words (D-366): 1 of 2 compared."))
    }
}
