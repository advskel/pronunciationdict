import Foundation
import PronounceKit
import Testing

@testable import PronouncePipeline

/// Tests of the line and comment parsers and the record collector shared by the importers.
internal struct ParsingTests {
    @Test
    internal func `REQ-IMP-1 an ARPAbet line splits into headword, suffix, phonemes, comment`() {
        let line = ARPAbetLine("LEAD(noun)  L EH1 D #@@{ \"usage\": \"metal\" }@@")
        #expect(line?.headword == "LEAD")
        #expect(line?.suffix == "noun")
        #expect(line?.isVariantNumber == false)
        #expect(line?.phonemes == "L EH1 D")
        #expect(line?.comment == "@@{ \"usage\": \"metal\" }@@")
        let variant = ARPAbetLine("lead(2) L IY1 D")
        #expect(variant?.suffix == "2")
        #expect(variant?.isVariantNumber == true)
        #expect(variant?.comment == nil)
        #expect(ARPAbetLine("lead") == nil)
        #expect(ARPAbetLine("lead   ") == nil)
        #expect(ARPAbetLine("(x) L")?.suffix == nil)
        #expect(ARPAbetLine("a L #")?.comment == nil)
    }

    @Test
    internal func `D-99 an AmEPD comment gives its usage, name, and language marks`() {
        let comment = AmEPDComment(
            #"@@{ "name": ["male", "family"], "lang": "ga", "usage": ["a", "b"] }@@ Eoin"#)
        #expect(
            comment
                == AmEPDComment(usages: ["a", "b"], names: ["male", "family"], languages: ["ga"]))
        #expect(AmEPDComment(nil) == AmEPDComment(usages: [], names: [], languages: []))
        #expect(
            AmEPDComment("Daughter of Oedipus")
                == AmEPDComment(usages: [], names: [], languages: []))
        #expect(AmEPDComment(#"@@{ "usage": 1 }@@"#) == nil)
        #expect(AmEPDComment(#"@@{ broken }@@"#) == nil)
    }

    @Test
    internal func `REQ-REC-3 the collector joins equal pronunciations and unites their tags`()
        throws
    {
        var collector = RecordCollector()
        let lid = try AmericanIPA("lid")
        collector.add(lid, spelling: "lead", kind: .word, tags: [.noun, .noun])
        collector.add(try AmericanIPA("lɛd"), spelling: "lead", kind: .word, tags: [.noun])
        collector.add(lid, spelling: "lead", kind: .word, tags: [.verb, .noun])
        collector.add(lid, spelling: "Lead", kind: .name, tags: [])
        let made = collector.records()
        #expect(made.rejects.isEmpty)
        #expect(made.records.map(\.spelling) == ["lead", "Lead"])
        #expect(made.records[0].pronunciations.map(\.tags) == [[.noun, .verb], [.noun]])
    }

    @Test
    internal func `REQ-REC-1 a record that breaks a rule is rejected, not repaired`() throws {
        var collector = RecordCollector()
        collector.add(try AmericanIPA("lid"), spelling: "''", kind: .word, tags: [])
        let made = collector.records()
        #expect(made.records.isEmpty)
        #expect(
            made.rejects.map(\.reason) == [
                .record(RecordError(field: "spelling", problem: .emptySearchKey))
            ])
    }

    @Test
    internal func `REQ-IMP-2 a rejected row is one line of the log, tabs and breaks removed`() {
        let row = RejectedRow(
            location: "line 3", reason: .notation(.unreadableSymbol("Q1")), text: "a\tb\nc")
        #expect(row.logLine == "line 3\tunreadable symbol\tQ1\ta b c")
        #expect(RejectedRow.logHeader == "location\treason\tsymbol\trow")
        let reasons: [RejectReason] = [
            .namesPlaceOrCompany, .malformedRow, .otherVarietyOfEnglish, .unknownTag("x"),
            .notation(.britishOnlySymbol("Q")), .notation(.invalid(.noPrimaryStress)),
            .notation(.invalid(.unknownSymbol("x"))), .notation(.malformedOptionalPart),
            .record(RecordError(field: "spelling", problem: .emptySearchKey)),
        ]
        #expect(
            reasons.map(\.description) == [
                "place or company (D-99)", "malformed row", "other variety of English (D-100)",
                "unknown tag x", "British-only symbol", "invalid pronunciation: noPrimaryStress",
                "unreadable symbol", "unreadable notation: malformedOptionalPart",
                "invalid record: spelling: emptySearchKey",
            ])
        #expect(reasons.map(\.symbol) == [nil, nil, nil, nil, "Q", nil, "x", nil, nil])
    }

    @Test
    internal func `REQ-IMP-2 only spaces are trimmed, so a tab in a row is rejected (R1-41)`()
        throws
    {
        #expect("  a b  ".trimmingSpaces == "a b")
        #expect("".trimmingSpaces.isEmpty)
        #expect("\ta\t".trimmingSpaces == "\ta\t")
        let result = try CMUdictImporter().importRows(
            from: Data("lead L EH1 D\t\n".utf8), file: "t")
        #expect(result.records.isEmpty)
        #expect(result.rejects.count == 1)
    }

    @Test
    internal func `REQ-IMP-2 lines end at LF or CRLF, and blank lines keep their place (R1-21)`() {
        #expect("a\nb\r\n\r\nc".fileLines == ["a", "b", "", "c"])
        #expect("a\n".fileLines == ["a", ""])
        #expect("".fileLines == [""])
    }
}
