import Testing

@testable import PronouncePipeline

/// Tests of the CSV reader of the report's test lists (D-116).
internal struct CSVTableTests {
    @Test
    internal func `D-116 a CSV table with quoted fields is read by its columns`() throws {
        let text =
            "ID,CITY,COUNTY\r\n1,Adak,\"Aleutians West\"\n2,\"Lee, Town\",\"say \"\"hi\"\"\"\n3,x,y"
        let table = try CSVTable(text, file: "c.csv")
        #expect(table.header == ["ID", "CITY", "COUNTY"])
        #expect(try table.column("CITY", file: "c.csv") == ["Adak", "Lee, Town", "x"])
        #expect(try table.column("COUNTY", file: "c.csv") == ["Aleutians West", "say \"hi\"", "y"])
    }

    @Test
    internal func `REQ-PIPE-3 a broken CSV table is refused`() throws {
        for bad in ["", "a,b\n1\n", "a\n\"open\n"] {
            #expect(throws: PipelineError.self) { try CSVTable(bad, file: "c.csv") }
        }
        let table = try CSVTable("a\n1\n", file: "c.csv")
        #expect(throws: PipelineError.self) { try table.column("b", file: "c.csv") }
    }
}
