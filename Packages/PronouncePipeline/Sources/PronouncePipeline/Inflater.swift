import Compression
import Foundation

/// Inflates raw deflate data through Apple's Compression framework, for the zip members of a
/// workbook (D-96) and the gzip file of the word frequency list (D-115).
internal enum Inflater {
    /// Inflates raw deflate data whose inflated size is known.
    ///
    /// - Parameters:
    ///   - packed: The compressed bytes.
    ///   - size: The size once inflated.
    /// - Returns: The inflated bytes, or nil when they do not inflate to that size.
    internal static func inflate(_ packed: [UInt8], size: Int) -> Data? {
        guard size > 0 else {
            return Data()
        }
        // One byte more than expected, so that data that inflates past `size` is caught.
        let capacity = size + 1
        var output = [UInt8](repeating: 0, count: capacity)
        let written = output.withUnsafeMutableBufferPointer { target -> Int in
            packed.withUnsafeBufferPointer { source -> Int in
                guard let targetStart = target.baseAddress, let sourceStart = source.baseAddress
                else {
                    return 0
                }
                // COMPRESSION_ZLIB is raw deflate, as a zip member and a gzip file hold it.
                return compression_decode_buffer(
                    targetStart, capacity, sourceStart, packed.count, nil, COMPRESSION_ZLIB)
            }
        }
        guard written == size else {
            return nil
        }
        return Data(output.prefix(size))
    }
}
