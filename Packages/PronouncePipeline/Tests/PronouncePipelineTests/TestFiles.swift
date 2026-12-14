import Compression
import Foundation

/// Small files made for the tests: a gzip file and wordfreq's MessagePack document (D-115).
internal enum TestFiles {
    /// The first byte of a gzip file.
    private static let gzipFirst: UInt8 = 0x1f

    /// The second byte of a gzip file.
    private static let gzipSecond: UInt8 = 0x8b

    /// The method byte of deflate.
    private static let deflate: UInt8 = 0x08

    /// The flag of a file name in the header.
    private static let nameFlag: UInt8 = 0x08

    /// The operating system byte that means "unknown".
    private static let unknownSystem: UInt8 = 0xff

    /// The header's four bytes of time and its extra-flags byte, all zero here.
    private static let zeroFields = 5

    /// The bytes of a CRC-32, which the reader does not check.
    private static let crcLength = 4

    /// How many bytes compressed output may need beyond its input.
    private static let slack = 1_024

    /// The bits in a byte.
    private static let byteBits = 8

    /// The first byte of a fixed MessagePack text.
    private static let fixString: UInt8 = 0xa0

    /// The longest fixed MessagePack text.
    private static let fixStringLimit = 32

    /// The type byte of a MessagePack text with a one-byte length.
    private static let str8: UInt8 = 0xd9

    /// The first byte of a fixed MessagePack list.
    private static let fixArray: UInt8 = 0x90

    /// The type byte of a MessagePack list with a two-byte length.
    private static let array16: UInt8 = 0xdc

    /// A fixed MessagePack map of two pairs.
    private static let mapOfTwo: UInt8 = 0x82

    /// Gzips bytes, as wordfreq's file is written: a header, raw deflate, and a trailer.
    ///
    /// - Parameters:
    ///   - data: The bytes.
    ///   - name: A file name to write in the header, or nil for none.
    /// - Returns: The gzip file.
    internal static func gzip(_ data: Data, name: String?) -> Data {
        let input = [UInt8](data)
        var output = [UInt8](repeating: 0, count: input.count + slack)
        let written = output.withUnsafeMutableBufferPointer { target -> Int in
            input.withUnsafeBufferPointer { source -> Int in
                guard let into = target.baseAddress, let from = source.baseAddress else {
                    return 0
                }
                return compression_encode_buffer(
                    into, target.count, from, source.count, nil, COMPRESSION_ZLIB)
            }
        }
        var file = [gzipFirst, gzipSecond, deflate, name == nil ? 0 : nameFlag]
        file += Array(repeating: 0, count: zeroFields) + [unknownSystem]
        if let name {
            file += Array(name.utf8) + [0]
        }
        file += output.prefix(written)
        file += Array(repeating: 0, count: crcLength)
        let size = UInt32(input.count)
        file += (0..<crcLength).map { UInt8(truncatingIfNeeded: size >> (byteBits * $0)) }
        return Data(file)
    }

    /// Writes a MessagePack text.
    ///
    /// - Parameter text: The text.
    /// - Returns: Its bytes, as a fixed text or a text with a one-byte length.
    internal static func pack(_ text: String) -> [UInt8] {
        let bytes = Array(text.utf8)
        guard bytes.count < fixStringLimit else {
            return [str8, UInt8(bytes.count)] + bytes
        }
        return [fixString | UInt8(bytes.count)] + bytes
    }

    /// Writes wordfreq's document: a header naming the format, then one list of words for each
    /// frequency.
    ///
    /// - Parameter buckets: The words of each frequency, most frequent first.
    /// - Returns: The MessagePack bytes.
    internal static func wordfreq(_ buckets: [[String]]) -> Data {
        var bytes: [UInt8] = [fixArray | UInt8(buckets.count + 1)]
        bytes += [mapOfTwo] + pack("format") + pack("cB") + pack("version") + [1]
        for bucket in buckets {
            bytes += [array16, 0, UInt8(bucket.count)] + bucket.flatMap(pack)
        }
        return Data(bytes)
    }
}
