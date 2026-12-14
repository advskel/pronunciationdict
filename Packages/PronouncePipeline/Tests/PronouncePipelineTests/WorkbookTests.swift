import Foundation
import Testing

@testable import PronouncePipeline

/// Tests of the zip and workbook readers and the Census name lists, on workbooks cut from the
/// 2020 Census's first-names file (A-9, D-96).
internal struct WorkbookTests {
    @Test
    internal func `D-96 a Census list is read by its column titles, with its ranks`() throws {
        let rows = try Workbook.rows(of: Fixture.data("first-names.xlsx"), file: "f")
        let list = try NameList(rows: rows, file: "f")
        #expect(
            list.names == [
                NameListEntry(name: "MICHAEL", rank: 1, count: 3_476_721),
                NameListEntry(name: "JOHN", rank: 2, count: 3_125_123),
                NameListEntry(name: "JAMES", rank: 3, count: 2_996_421),
                NameListEntry(name: "DOGLAS", rank: 53_614, count: 91),
                NameListEntry(name: "JESUE", rank: 53_614, count: 91),
            ])
        #expect(list.rejects.map(\.location) == ["row 7"])
        #expect(list.rejects.map(\.reason) == [.malformedRow])
    }

    @Test
    internal func `D-96 a stored workbook with rich and inline text is read`() throws {
        let rows = try Workbook.rows(of: Fixture.data("stored.xlsx"), file: "s")
        #expect(rows == [["LAST NAME", "RANK", "FREQUENCY (COUNT)"], ["SMITH", "1", "2442977"]])
        let list = try NameList(rows: rows, file: "s")
        #expect(list.names == [NameListEntry(name: "SMITH", rank: 1, count: 2_442_977)])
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
    }
}
