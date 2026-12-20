import Foundation
import Testing

@testable import PronouncePipeline

/// Tests of reading the snapshots' tar archives (D-170).
internal struct TarArchiveTests {
    /// The size of a tar block.
    private static let blockSize = 512

    /// Where a header's size field starts.
    private static let sizeOffset = 124

    /// How many digits a header's size field holds, before its closing byte.
    private static let sizeDigits = 11

    /// Where a header's type flag is.
    private static let typeOffset = 156

    /// Where a header's owner and group names lie, ustar's `uname` and `gname`.
    private static let ownerRange = 265..<329

    /// The owner and group names the test archives carry: neutral ones, no account's (D-355).
    private static let neutralOwners: Set<String> = ["user", "staff"]

    /// How many letters the bodies cycle through.
    private static let alphabet = 26

    /// The name of the one file in a made archive.
    private static let nameText = "a.txt"

    /// A compressed archive of one regular file whose header gives a size field as written.
    ///
    /// - Parameters:
    ///   - size: The size field's text.
    ///   - body: How many bytes of "abc…" follow the header.
    /// - Returns: The archive, gzip-compressed, with its two closing blocks.
    /// - Throws: `PipelineError` when it cannot be compressed.
    private static func archive(size: String, body: Int) throws(PipelineError) -> Data {
        var header = [UInt8](repeating: 0, count: blockSize)
        header.replaceSubrange(0..<nameText.utf8.count, with: Array(nameText.utf8))
        header.replaceSubrange(sizeOffset..<(sizeOffset + size.utf8.count), with: Array(size.utf8))
        header[typeOffset] = UInt8(ascii: "0")
        var tar = header
        let bodyBytes = (0..<body).map { UInt8(ascii: "a") + UInt8($0 % alphabet) }
        tar += bodyBytes
        tar += [UInt8](repeating: 0, count: (blockSize - body % blockSize) % blockSize)
        tar += [UInt8](repeating: 0, count: blockSize * 2)
        return try GzipWriter.gzip(Data(tar))
    }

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
    internal func `D-355 the test archives name no account as an entry's owner or group`() throws {
        for file in ["voa-snapshot.tar.gz", "sayhow-snapshot.tar.gz"] {
            let tar = [UInt8](try #require(GzipFile.inflate(Fixture.data(file))))
            var offset = 0
            var headers = 0
            while offset + Self.blockSize <= tar.count {
                let header = tar[offset..<(offset + Self.blockSize)]
                if header.allSatisfy({ $0 == 0 }) {
                    break
                }
                let names = header[
                    (offset + Self.ownerRange.lowerBound)..<(offset + Self.ownerRange.upperBound)
                ]
                .split(separator: 0).compactMap { String(bytes: $0, encoding: .utf8) }
                #expect(Set(names).isSubset(of: Self.neutralOwners), "\(file): \(names)")
                let sizeStart = offset + Self.sizeOffset
                let sizeText = try #require(
                    String(bytes: tar[sizeStart..<(sizeStart + Self.sizeDigits)], encoding: .utf8))
                let size = try #require(Int(sizeText, radix: 8))
                offset +=
                    Self.blockSize + (size + Self.blockSize - 1) / Self.blockSize * Self.blockSize
                headers += 1
            }
            #expect(headers > 0)
        }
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

    @Test
    internal func `REQ-SEC-5 a size that is not plain octal digits is refused`() throws {
        // R2-21: Int("-1", radix: 8) is −1, which would read before the entry.
        for size in ["-1", "+17", "1x", "8", ""] {
            #expect(
                throws: PipelineError.unreadableFile(
                    file: "f", reason: "a tar header without a size")
            ) {
                try TarArchive.files(in: try Self.archive(size: size, body: 0), file: "f")
            }
        }
    }

    @Test
    internal func `REQ-SEC-5 an entry that runs past the end is refused`() throws {
        #expect(
            throws: PipelineError.unreadableFile(file: "f", reason: "a tar entry runs past the end")
        ) {
            try TarArchive.files(in: try Self.archive(size: "7777", body: 0), file: "f")
        }
        let files = try TarArchive.files(in: try Self.archive(size: "3", body: 3), file: "f")
        #expect(files["a.txt"] == Data("abc".utf8))
    }
}
