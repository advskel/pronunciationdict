import Foundation

/// Reads the lines of a gzip file as a stream (D-139).
///
/// It reads a chunk at a time from disk, inflated a chunk at a time through Apple's Compression
/// framework, so a file of gigabytes is never held whole in memory nor unpacked to disk. The file
/// holds one member, as kaikki.org writes it.
internal struct GzipLineStream {
    /// The byte that ends a line.
    private static let newline: UInt8 = 0x0A

    /// The file.
    internal let url: URL

    /// The file's path from the repository's folder, for errors.
    internal let path: String

    /// How many bytes are read or inflated at a time; tests set a few, so that a line spans
    /// several reads.
    internal var chunk = GzipReader.defaultChunk

    /// Calls a closure with each line of the inflated file, without its line break, in order.
    ///
    /// - Parameter body: What to do with a line; an error it throws stops the reading.
    /// - Throws: `PipelineError.unreadableFile` when the file cannot be read, is not gzip, or is
    ///   damaged, and whatever `body` throws.
    internal func forEachLine(_ body: (Data) throws(PipelineError) -> Void) throws(PipelineError) {
        guard let handle = try? FileHandle(forReadingFrom: url) else {
            throw .unreadableFile(file: path, reason: "it cannot be opened")
        }
        defer {
            try? handle.close()
        }
        var reader = GzipReader(handle: handle, path: path, chunk: chunk)
        var pending = Data()
        let emit = { (piece: Data) throws(PipelineError) in
            pending.append(piece)
            var start = pending.startIndex
            while let end = pending[start...].firstIndex(of: Self.newline) {
                try body(pending[start..<end])
                start = pending.index(after: end)
            }
            pending.removeSubrange(pending.startIndex..<start)
        }
        try reader.startMember()
        try reader.inflateMember(into: emit)
        try reader.finish()
        if !pending.isEmpty {
            try body(pending)
        }
    }
}
