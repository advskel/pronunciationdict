import Foundation
import PronounceKit
import Testing

@testable import PronouncePipeline

/// Tests of the evaluation set and `evaluate` (`08` §3).
internal struct EvaluationTests {
    /// The repository's folder, found from this file's place in it.
    internal static let repository = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent()
        .deletingLastPathComponent()
        .deletingLastPathComponent()
        .deletingLastPathComponent()
        .deletingLastPathComponent()

    /// A set of every category at its floor, made of copies of one valid item each.
    ///
    /// - Parameter short: A category to give one item fewer than its floor, if any.
    /// - Returns: The set.
    /// - Throws: `PipelineError` for a line that cannot be read.
    private static func fullSet(short: EvaluationCategory? = nil) throws -> [EvaluationItem] {
        var lines: [String] = []
        for (category, floor) in PipelineConstants.evaluationFloors {
            let count = category == short ? floor - 1 : floor
            for index in 0..<count {
                let spelling = "\(category.rawValue)\(index)".filter(\.isLetter) + "x\(index)"
                let prons =
                    category == .sameSpelling
                    ? [
                        EvaluationFixture.pron("lid", tags: ["verb"], label: nil),
                        EvaluationFixture.pron("lɛd", tags: ["noun"], label: nil),
                    ]
                    : [EvaluationFixture.pron("lid")]
                        + (category == .loanword
                            ? [#"{"ipa": "lid", "lang": "fr", "label": "original", "tags": []}"#]
                            : [])
                let extra =
                    category == .loanword
                    ? #", "original_sources": [{"name": "Larousse", "#
                        + #""link": "https://www.larousse.fr/x", "says": "lid", "#
                        + #""checked": "2026-12-18"}]"#
                    : ""
                lines.append(
                    EvaluationFixture.line(
                        spelling,
                        prons: prons,
                        category: category.rawValue,
                        extra: extra
                    )
                )
            }
        }
        return try EvaluationFixture.items(lines)
    }

    @Test
    internal func `REQ-EVAL-1 an item is a record with its category, why chosen, and sources`()
        throws
    {
        let items = try EvaluationFixture.items([EvaluationFixture.peabody, EvaluationFixture.lead])
        #expect(items.count == 2)
        #expect(items[0].record.context == "Peabody, Massachusetts")
        #expect(items[0].category == .massachusettsPlace)
        #expect(items[0].half == .misleading)
        #expect(items[0].sources.map(\.name) == ["Merriam-Webster", "MassDOT"])
        #expect(items[1].accepted.count == 2)
    }

    @Test
    internal func `D-403 a fictional name of the set is fiction with its series`() throws {
        let line = { (kind: String, context: String) in
            EvaluationFixture.line(
                "Fremen",
                kind: kind,
                context: context,
                prons: [EvaluationFixture.pron("ˈfɹɛmən")],
                category: EvaluationCategory.fictionalName.rawValue
            )
        }
        let items = try EvaluationFixture.items([line("fiction", "Dune"), line("name", "")])
        let problems = EvaluationSet.problems(items).filter { $0.contains("D-403: a fictional") }
        #expect(problems.count == 1)
    }

    @Test
    internal func `REQ-REC-3 an item breaking the record rules is refused with its line`() throws {
        let unknownField = EvaluationFixture.line(
            "lead",
            prons: [EvaluationFixture.pron("lid")],
            category: "slang",
            extra: #", "colour": "red""#
        )
        #expect(throws: PipelineError.self) {
            try EvaluationFixture.items([EvaluationFixture.peabody, unknownField])
        }
        let badCategory = EvaluationFixture.peabody.replacingOccurrences(
            of: "massachusetts-place", with: "town")
        #expect(throws: PipelineError.self) { try EvaluationFixture.items([badCategory]) }
    }

    @Test
    internal func `P-EVAL-1 P-EVAL-2 a set at every floor passes, one short fails`() throws {
        #expect(EvaluationSet.problems(try Self.fullSet()).isEmpty)
        let short = EvaluationSet.problems(try Self.fullSet(short: .slang))
        #expect(short.contains { $0.hasPrefix("P-EVAL-2: 29 slang") })
        // The floors add up to more than P-EVAL-1, so only a set cut short is under it.
        let small = EvaluationSet.problems(Array(try Self.fullSet().prefix(299)))
        #expect(small.contains { $0.hasPrefix("P-EVAL-1: 299") })
    }

    @Test
    internal func `D-287 a source must be https, dated, and not one of the dictionary's own`()
        throws
    {
        let wiki = EvaluationFixture.peabody.replacingOccurrences(
            of: "https://www.mass.gov/guide.pdf", with: "https://en.wikipedia.org/wiki/Peabody")
        let problems = EvaluationSet.problems(try EvaluationFixture.items([wiki]))
        #expect(problems.contains { $0.contains("MassDOT is one of the dictionary's own sources") })
        let plain = EvaluationFixture.peabody.replacingOccurrences(
            of: "https://www.mass", with: "http://www.mass"
        )
        .replacingOccurrences(of: "\"2026-12-18\"}]", with: "\"Dec 18\"}]")
        let more = EvaluationSet.problems(try EvaluationFixture.items([plain]))
        #expect(more.contains { $0.contains("link is not https") })
        #expect(more.contains { $0.contains("date is not YYYY-MM-DD") })
        #expect(
            EvaluationSet.isDictionarySource(
                "https://www.loc.gov/nls/who-we-are/guidelines-and-specifications/say-how/a"))
        #expect(!EvaluationSet.isDictionarySource("https://www.loc.gov/other"))
        #expect(EvaluationSet.isDictionarySource("https://pronounce.voanews.com/x"))
        #expect(!EvaluationSet.isDictionarySource("https://www.voanews.com/a/x"))
    }

    @Test
    internal func `D-287 every link the manifest gives for a dictionary source is refused`()
        throws
    {
        let manifest = try Manifest.read(root: Self.repository)
        let own: Set = [
            "wikipedia", "sayhow", "voa", "misaki_gold", "misaki_silver", "wiktionary", "amepd",
            "cmudict", "moby",
        ]
        let links = manifest.sources.filter { own.contains($0.code) }
            .flatMap { [$0.url] + $0.files.map(\.url) }
        #expect(links.count > own.count)
        for link in links {
            #expect(EvaluationSet.isDictionarySource(link), "\(link)")
        }
        #expect(
            EvaluationSet.isDictionarySource(
                "https://www.gutenberg.org/files/3205/files/mpron.txt"))
        #expect(!EvaluationSet.isDictionarySource("https://raw.githubusercontent.com/other/x"))
    }

    @Test
    internal func `D-287 a loanword needs its original and that source`() throws {
        let line = EvaluationFixture.line(
            "gnocchi", prons: [EvaluationFixture.pron("ˈnɑki")], category: "loanword")
        let problems = EvaluationSet.problems(try EvaluationFixture.items([line]))
        #expect(problems.contains { $0.contains("needs its original pronunciation") })
        #expect(problems.contains { $0.contains("original_sources needs 1") })
    }

    @Test
    internal func `D-289 a same-spelling item is a word with two tagged pronunciations`() throws {
        let one = EvaluationFixture.line(
            "lead",
            prons: [EvaluationFixture.pron("lid", tags: ["verb"], label: nil)],
            category: "same-spelling"
        )
        let untagged = EvaluationFixture.line(
            "bass",
            prons: [EvaluationFixture.pron("beɪs"), EvaluationFixture.pron("bæs")],
            category: "same-spelling"
        )
        let problems = EvaluationSet.problems(try EvaluationFixture.items([one, untagged]))
        #expect(problems.count { $0.contains("D-289") } == 2)
        #expect(
            !EvaluationSet.problems(try EvaluationFixture.items([EvaluationFixture.lead]))
                .contains { $0.contains("D-289") })
    }

    @Test
    internal func `REQ-EVAL-1 no two items share spelling, kind, and context`() throws {
        let problems = EvaluationSet.problems(
            try EvaluationFixture.items([EvaluationFixture.lead, EvaluationFixture.lead]))
        #expect(problems.contains { $0.contains("same spelling, kind, and context") })
    }

    @Test
    internal func `D-116 the report's slang and loanword rows come from the evaluation set`()
        throws
    {
        let slang = EvaluationFixture.line(
            "lead", prons: [EvaluationFixture.pron("lid")], category: "slang")
        let root = try BuildFixture.root()
        try root.write(Data((slang + "\n").utf8), to: PipelineConstants.evaluationSetPath)
        _ = try BuildRunner(root: root.url).run()
        let report = try ReportCommand.text(root: root.url)
        #expect(report.contains("| Slang of the evaluation set | 1 | "))
        #expect(report.contains("| — | — | — |"))
        #expect(report.contains("| Loanwords of the evaluation set | — | no evaluation set"))
    }

    @Test
    internal func `REQ-EVAL-1 the committed evaluation set meets its rules`() throws {
        let items = try EvaluationSet.read(root: Self.repository)
        let problems = EvaluationSet.problems(items)
        #expect(problems.isEmpty, "\(problems.prefix(20))")
    }
}
