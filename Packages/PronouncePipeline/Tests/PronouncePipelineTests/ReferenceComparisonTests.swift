import Foundation
import PronounceKit
import PronounceStore
import Testing

@testable import PronouncePipeline

/// Tests of measuring our sounds against a reference's (REQ-EVAL-7, REQ-REV-14).
@Suite(.timeLimit(.minutes(1)))
internal struct ReferenceComparisonTests {
    /// The folder of the test's dictionary, kept while the test runs.
    private let root: TemporaryRoot

    /// The comparison, over a dictionary with no entry that matters: the entries are given.
    private let comparison: ReferenceComparison

    /// Makes the comparison.
    ///
    /// - Throws: An error when the dictionary cannot be made.
    internal init() throws {
        root = try TemporaryRoot()
        let url = root.url.appendingPathComponent("d.sqlite")
        try CompareFixture.write([(try CompareFixture.entry("a", .word, ["ə"]), 1)], to: url)
        comparison = ReferenceComparison(
            dictionary: try DictionaryReader(url: url), popularity: ["zam": 80])
    }

    /// Measures a row of the second reference against entries.
    ///
    /// - Parameters:
    ///   - line: The row's line.
    ///   - entries: The entries, in order.
    ///   - table: The table.
    /// - Returns: What became of it.
    /// - Throws: An error when the row cannot be read.
    private func outcome(
        _ line: String, _ entries: [Entry], table: String = CompareFixture.secondTable
    ) throws -> RowOutcome {
        let row = try #require(try CompareFixture.rows([line], table: table).first)
        return comparison.outcome(of: row, entries: entries)
    }

    /// The measured row of an outcome.
    ///
    /// - Parameters:
    ///   - line: The row's line.
    ///   - entries: The entries, in order.
    ///   - table: The table.
    /// - Returns: The row.
    /// - Throws: An error when the row was not measured.
    private func compared(
        _ line: String, _ entries: [Entry], table: String = CompareFixture.secondTable
    ) throws -> ComparedRow {
        let outcome = try outcome(line, entries, table: table)
        guard case .compared(let row) = outcome else {
            throw CocoaError(.featureUnsupported)
        }
        return row
    }

    @Test
    internal func `REQ-EVAL-7 our first sound and our nearest are measured`() throws {
        let entries = [
            try CompareFixture.entry("Zam", .name, ["zɛm"], .init(sources: [.generated])),
            try CompareFixture.entry("zam", .word, ["zæm"]),
        ]
        // The reference's capitals decide which entry comes first (REQ-FLOW-4).
        let name = try compared("Zam\tz1m", entries)
        #expect(name.first == .oneOff && name.nearest == .same)
        #expect(name.kind == .name && name.support == .generatedOnly && name.popularity == 80)
        #expect(name.shown == ["zɛm", "zæm"] && name.isWhole)
        let both = try CompareFixture.entry(
            "zam",
            .word,
            ["zæm"],
            .init(sources: [PipelineConstants.cmudict, PipelineConstants.wiktionary])
        )
        #expect(try compared("zam\tz1m", [both]).support == .severalFamilies)
        #expect(try compared("zam\tz1m", [entries[1]]).hasOneFamily)
    }

    @Test
    internal func `REQ-EVAL-7 ə and ʌ, and -ʃənəl and -ʃnəl, read alike`() throws {
        let stressed = try CompareFixture.entry("zumma", .word, ["ˈzʌmə"])
        #expect(try compared("zumma\t^z7.m7", [stressed]).first == .same)
        let short = try CompareFixture.entry("zashnal", .word, ["ˈzæʃnəl"])
        #expect(try compared("zashnal\t^z1.zh7.n7l", [short]).first == .same)
        let long = try CompareFixture.entry("zashnal", .word, ["ˈzæʃənəl"])
        #expect(try compared("zashnal\t^z1zh.n7l", [long]).first == .same)
        let rhotic = try CompareFixture.entry("zurro", .word, ["ˈzɝoʊ"])
        #expect(try compared("zurro\t^z7r.6", [rhotic]).first == .same)
    }

    @Test
    internal func `REQ-EVAL-7 a row about one person is compared with that entry`() throws {
        let entries = [
            try CompareFixture.entry("Zam", .name, ["zæm"]),
            try CompareFixture.entry("Zam", .person, ["zɛm"], .init(context: "Bob Zam")),
            try CompareFixture.entry("Zam", .place, ["zɑm"], .init(context: "Zam, Ohio")),
        ]
        let table = CompareFixture.firstTable
        let person = try compared("Zam@Bob\t*zEm", entries, table: table)
        #expect(person.first == .same && person.kind == .person && !person.isWhole)
        guard case .noSuchPerson = try outcome("Zam@Al\t*zEm", entries, table: table) else {
            Issue.record("a person without an entry was compared")
            return
        }
        #expect(try compared("Zam\t*zAAm (spot)", entries, table: table).kind == .place)
        // Without an entry of the kind, every entry counts.
        let name = try compared("Zam\t*zAm (spot)", [entries[0]], table: table)
        #expect(name.kind == .name && name.isWhole)
    }

    @Test
    internal func `REQ-EVAL-7 a row without an entry or a whole sound is not measured`() throws {
        let zam = try CompareFixture.entry("zam", .word, ["zæm"])
        let place = try CompareFixture.entry("Pito", .place, ["ˈpitoʊ"], .init(context: "Zam"))
        guard case .missing = try outcome("zam\tz1m", [place]),
            case .unread = try outcome("zam\t.m7", [zam])
        else {
            Issue.record("a row was measured")
            return
        }
    }

    @Test
    internal func `REQ-EVAL-7 the noun and the verb of a split word are checked`() throws {
        let line = "zemit\t^z3.m4t (thing) / z7.^m4t (deed)"
        let noun = try CompareFixture.entry("zemit", .word, ["ˈzɛmɪt"], .init(sense: [.noun]))
        let verb = try CompareFixture.entry("zemit", .word, ["zəˈmɪt"], .init(sense: [.verb]))
        let past = try CompareFixture.entry("zemit", .word, ["zəˈmɪt"], .init(sense: [.past]))
        let adjective = try CompareFixture.entry(
            "zemit", .word, ["zəˈmɪt"], .init(sense: [.adjective]))
        let whole = try CompareFixture.entry("zemit", .word, ["ˈzɛmɪt", "zəˈmɪt"])
        #expect(try compared(line, [noun, verb]).uses == .bothRight(startsAlike: true))
        #expect(try compared(line, [past, noun]).uses == .bothRight(startsAlike: false))
        #expect(try compared(line, [whole]).uses == .notSplit)
        #expect(try compared(line, [noun]).uses == .soundMissing)
        #expect(try compared(line, [noun, adjective]).uses == .wrongUse)
        // One sound for both, or no use given: nothing to check.
        #expect(try compared("zemit\t^z3.m4t (thing) / ^z3.m4d (deed)", [whole]).uses == nil)
        #expect(try compared("zemit\t^z3.m4t", [whole]).uses == nil)
    }

    @Test
    internal func `REQ-EVAL-7 a word both references say otherwise is found`() throws {
        let zam = try CompareFixture.entry("zam", .word, ["zæm", "zɛm"])
        let row = { (line: String, table: String) in try compared(line, [zam], table: table) }
        let first = CompareFixture.firstTable
        let second = CompareFixture.secondTable
        let other = try #require(
            SharedWord.all(
                first: [try row("zam\t*zQm", first)], second: [try row("zam\tz8m", second)]
            ).first)
        #expect(other.bothDifferFromAll && other.bothDifferFromFirst && other.isAgreed)
        #expect(other.line == "zam\t80\tzæm, zɛm\tzum\tzum\tyes")
        let order = try #require(
            SharedWord.all(
                first: [try row("zam\t*zEm", first)], second: [try row("zam\tz5m", second)]
            ).first)
        #expect(!order.bothDifferFromAll && order.bothDifferFromFirst && !order.isAgreed)
        #expect(!order.bothHaveFirst)
        #expect(
            SharedWord.all(first: [try row("zam\t*zEm", first)], second: []).isEmpty)
    }
}
