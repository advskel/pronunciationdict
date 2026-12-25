import Foundation
import Testing

@testable import PronouncePipeline

/// Tests of the zip and workbook readers and the Census name lists, on workbooks cut from the
/// 2020 Census's first-names and last-names files (A-9, D-96).
internal struct WorkbookTests {
    @Test
    internal func `D-96 a Census list is read by its column titles, with its ranks`() throws {
        let rows = try Workbook.rows(of: Fixture.data("first-names.xlsx"), file: "f")
        let list = try NameList(rows: rows, file: "f")
        #expect(
            list.names == [
                NameListEntry(name: "MICHAEL", rank: 1),
                NameListEntry(name: "JOHN", rank: 2),
                NameListEntry(name: "JAMES", rank: 3),
                NameListEntry(name: "DOGLAS", rank: 53_614),
                NameListEntry(name: "JESUE", rank: 53_614),
            ])
        #expect(list.rejects.map(\.location) == ["row 7"])
        #expect(list.rejects.map(\.reason) == [.malformedRow])
    }

    @Test
    internal func `D-96 a stored workbook with rich and inline text is read`() throws {
        let rows = try Workbook.rows(of: Fixture.data("stored.xlsx"), file: "s")
        #expect(rows == [["LAST NAME", "RANK", "FREQUENCY (COUNT)"], ["SMITH", "1", "2442977"]])
        let list = try NameList(rows: rows, file: "s")
        #expect(list.names == [NameListEntry(name: "SMITH", rank: 1)])
    }

    @Test
    internal func `REQ-PIPE-3 a sheet without the titles or a broken workbook is refused`() {
        #expect(throws: PipelineError.self) { try NameList(rows: [["A", "B"]], file: "f") }
        #expect(throws: PipelineError.self) {
            try Workbook.rows(of: Fixture.data("bad-index.xlsx"), file: "b")
        }
        #expect(throws: PipelineError.self) { try Workbook.rows(of: Data("x".utf8), file: "x") }
    }

    @Test
    internal func `D-96 the zip reader finds members and refuses damage`() throws {
        let data = Fixture.data("first-names.xlsx")
        let archive = try ZipArchive(data: data)
        #expect(throws: ZipError.missingMember("nothing")) { try archive.member("nothing") }
        #expect(try archive.member("_rels/").isEmpty)
        #expect(throws: ZipError.notAZipFile) { try ZipArchive(data: Data()) }
        #expect(throws: ZipError.notAZipFile) { try ZipArchive(data: Data(count: 100)) }
        var cut = data
        cut.replaceSubrange(0..<4, with: [0, 0, 0, 0])
        let damaged = try ZipArchive(data: cut)
        #expect(throws: ZipError.damaged) { try damaged.member("[Content_Types].xml") }
        let errors: [ZipError] = [
            .damaged, .missingMember("m"), .notAZipFile, .unsupported("ZIP64"),
        ]
        #expect(
            errors.map(\.description) == [
                "the zip file is damaged", "the zip file has no m", "not a zip file",
                "the zip file uses ZIP64, which is not supported",
            ])
    }

    @Test
    internal func `D-96 a column name becomes its index`() {
        #expect(SheetParser.column(of: "A1") == 0)
        #expect(SheetParser.column(of: "G53619") == 6)
        #expect(SheetParser.column(of: "AA3") == 26)
        #expect(SheetParser.column(of: "12") == nil)
        #expect(SheetParser.column(of: "XFD1") == 16_383)
    }

    @Test
    internal func `REQ-PIPE-3 a column past XFD fails plainly instead of crashing (R1-36)`() {
        #expect(SheetParser.column(of: "XFE1") == nil)
        #expect(SheetParser.column(of: "ZZZZZZ1") == nil)
        #expect(SheetParser.column(of: String(repeating: "Z", count: 14) + "1") == nil)
        #expect(
            throws: PipelineError.unreadableFile(
                file: "b", reason: "a cell reference ZZZZZZZZZZZZZZ4 names no column from A to XFD")
        ) {
            try Workbook.rows(of: Fixture.data("bad-column.xlsx"), file: "b")
        }
    }

    @Test
    internal func `D-96 the last-names list is read from a workbook cut from its file`() throws {
        let rows = try Workbook.rows(of: Fixture.data("last-names.xlsx"), file: "l")
        #expect(rows[2].count == 11)
        let list = try NameList(rows: rows, file: "l")
        #expect(
            list.names.map { NameListEntry(name: $0.name, rank: $0.rank) } == [
                NameListEntry(name: "SMITH", rank: 1), NameListEntry(name: "JOHNSON", rank: 2),
                NameListEntry(name: "WILLIAMS", rank: 3), NameListEntry(name: "NA", rank: 1_685),
                NameListEntry(name: "NULL", rank: 5_049),
                NameListEntry(name: "UTENDORF", rank: 156_616),
                NameListEntry(name: "DREWNO", rank: 156_621),
            ])
        #expect(list.rejects.isEmpty)
        // REQ-MRG-14: 16,139 of the 2,369,644 people named Smith are Asian.
        let share = try #require(list.names.first?.asianShare)
        #expect((share * 1_000).rounded() == 7)
    }

    @Test
    internal func `REQ-LIC-6 the Census workbook fixtures keep no document properties`() throws {
        // The real workbook names its creator and last editor; the fixtures keep only the
        // sheets the tests read (R4-4).
        for file in ["first-names.xlsx", "last-names.xlsx"] {
            let archive = try ZipArchive(data: Fixture.data(file))
            for member in ["docProps/core.xml", "docProps/app.xml"] {
                #expect(throws: ZipError.missingMember(member), "\(file)") {
                    try archive.member(member)
                }
            }
        }
    }

    @Test
    internal func `D-96 a Census row needs a name and a rank, not a count (R1-54, R1-42)`() throws {
        let rows = [
            ["LAST NAME", "RANK"], [" SMITH ", "1"], ["JONES", ""], ["\tLEE", "3"],
        ]
        let list = try NameList(rows: rows, file: "f")
        #expect(
            list.names == [
                NameListEntry(name: "SMITH", rank: 1), NameListEntry(name: "\tLEE", rank: 3),
            ])
        #expect(list.rejects.map(\.location) == ["row 3"])
    }
}
