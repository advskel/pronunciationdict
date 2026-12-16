import Foundation
import Testing

@testable import PronouncePipeline

/// Tests of reading the snapshots' tar archives (D-170).
internal struct TarArchiveTests {
    @Test
    internal func `D-170 regular files are read by path, extended headers skipped`() throws {
        let files = try TarArchive.files(
            in: Fixture.data("voa-snapshot.tar.gz"), file: "voa-snapshot.tar.gz")
        #expect(files.count == 12)
        #expect(files.keys.allSatisfy { $0.hasPrefix("voa/2026-12-12/") })
        let page = try #require(files["voa/2026-12-12/detail/10.html"])
        #expect(String(bytes: page, encoding: .utf8)?.contains("ABBAS, FERHAT") == true)
    }

    @Test
    internal func `D-170 a file that is not a compressed archive is refused`() {
        #expect(throws: PipelineError.unreadableFile(file: "f", reason: "not a gzip file")) {
            try TarArchive.files(in: Data("plain".utf8), file: "f")
        }
        #expect(
            throws: PipelineError.unreadableFile(file: "f", reason: "the tar archive has no end")
        ) {
            try TarArchive.files(in: Fixture.data("lines.gz"), file: "f")
        }
    }
}
