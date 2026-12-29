import Compression
import Foundation

/// Reads a gzip file's compressed bytes for `GzipLineStream`: the bytes read so far and where
/// reading stands in them.
internal struct GzipReader {
    /// How many bytes are read from disk, or inflated in one step, at a time, unless a test asks
    /// for fewer.
    internal static let defaultChunk = 4 << 20

    /// The file.
    internal let handle: FileHandle

    /// The file's path, for errors.
    internal let path: String

    /// How many compressed bytes are read from disk at a time, and how many inflated bytes one
    /// step of the inflater may write.
    internal var chunk = Self.defaultChunk

    /// Compressed bytes read and not yet used.
    internal var bytes: [UInt8] = []

    /// Whether the end of the file has been reached.
    internal var isAtEnd = false

    /// How many bytes have been inflated.
    internal var inflated: UInt64 = 0

    /// Reads more compressed bytes after those at hand.
    ///
    /// - Returns: False at the end of the file.
    /// - Throws: `PipelineError.unreadableFile` when the file cannot be read.
    internal mutating func refill() throws(PipelineError) -> Bool {
        guard !isAtEnd else {
            return false
        }
        let read: Data
        do {
            // Without a pool of its own each chunk would stay until the program ends (M35).
            read = try autoreleasepool { try handle.read(upToCount: chunk) ?? Data() }
        } catch {
            throw .unreadableFile(file: path, reason: error.localizedDescription)
        }
        if read.isEmpty {
            isAtEnd = true
            return false
        }
        bytes.append(contentsOf: read)
        return true
    }

    /// Reads the member's header and drops it.
    ///
    /// - Throws: `PipelineError.unreadableFile` when the bytes are not gzip or the header is cut
    ///   off.
    internal mutating func startMember() throws(PipelineError) {
        while true {
            switch GzipFile.header(in: bytes, from: 0) {
            case .body(let start):
                bytes.removeFirst(start)
                return

            case .incomplete:
                guard try refill() else {
                    throw .unreadableFile(file: path, reason: "a gzip header is cut off")
                }

            case .notGzip:
                throw .unreadableFile(file: path, reason: "it is not a gzip file")
            }
        }
    }

    /// Inflates one member's deflate data, then drops its trailer.
    ///
    /// - Parameter emit: Takes each piece of inflated bytes.
    /// - Throws: `PipelineError.unreadableFile` when the data is damaged or cut off, and
    ///   whatever `emit` throws.
    internal mutating func inflateMember(into emit: (Data) throws(PipelineError) -> Void)
        throws(PipelineError)
    {
        let stream = UnsafeMutablePointer<compression_stream>.allocate(capacity: 1)
        defer {
            stream.deallocate()
        }
        // COMPRESSION_ZLIB is raw deflate, as a gzip member holds it.
        guard
            compression_stream_init(stream, COMPRESSION_STREAM_DECODE, COMPRESSION_ZLIB)
                == COMPRESSION_STATUS_OK
        else {
            throw .unreadableFile(file: path, reason: "the inflater cannot start")
        }
        defer {
            compression_stream_destroy(stream)
        }
        var output = [UInt8](repeating: 0, count: chunk)
        var status = COMPRESSION_STATUS_OK
        while status == COMPRESSION_STATUS_OK {
            if bytes.isEmpty, !isAtEnd {
                _ = try refill()
            }
            let flags = isAtEnd ? Int32(COMPRESSION_STREAM_FINALIZE.rawValue) : 0
            let step = InflaterStep.run(stream, input: bytes, output: &output, flags: flags)
            let used = step.used
            let written = step.written
            status = step.status
            guard status != COMPRESSION_STATUS_ERROR else {
                throw .unreadableFile(file: path, reason: "the deflate data is damaged")
            }
            inflated += UInt64(written)
            if written > 0 {
                try autoreleasepool { () throws(PipelineError) in
                    try emit(Data(output[0..<written]))
                }
            }
            bytes.removeFirst(used)
            let isStuck = used == 0 && written == 0 && status == COMPRESSION_STATUS_OK
            if isStuck {
                // The inflater needs more input: at the end of the file, the data is cut off.
                let hadEnded = isAtEnd
                if try !refill(), hadEnded {
                    throw .unreadableFile(file: path, reason: "the deflate data is cut off")
                }
            }
        }
    }

    /// Checks the size the file's last trailer gives against the bytes inflated.
    ///
    /// Apple's inflater may read past the end of the deflate data, so a second member could
    /// not be found where it starts. A file of several members shows here, since its last
    /// trailer gives only the last member's size.
    ///
    /// - Throws: `PipelineError.unreadableFile` when the sizes differ.
    internal func finish() throws(PipelineError) {
        let trailer: Data
        do {
            let end = try handle.seekToEnd()
            try handle.seek(toOffset: end - UInt64(min(end, UInt64(GzipFile.trailerSize))))
            trailer = try handle.read(upToCount: GzipFile.trailerSize) ?? Data()
        } catch {
            throw .unreadableFile(file: path, reason: error.localizedDescription)
        }
        let sizeBytes = trailer.suffix(MemoryLayout<UInt32>.size)
        let size = sizeBytes.reversed().reduce(UInt32(0)) { total, byte in
            total << UInt8.bitWidth | UInt32(byte)
        }
        guard sizeBytes.count == MemoryLayout<UInt32>.size,
            size == UInt32(truncatingIfNeeded: inflated)
        else {
            throw .unreadableFile(
                file: path,
                reason: "its trailer gives another size: a damaged file, or several members")
        }
    }
}
