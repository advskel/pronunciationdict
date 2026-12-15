import Foundation

/// Writes bytes as one gzip member (RFC 1952), for the Wikipedia snapshot (D-155).
///
/// The body is deflated by Apple's own zlib coder; the header carries no name and no time, so the
/// same bytes always give the same file.
internal enum GzipWriter {
    /// The first magic byte of a gzip member.
    private static let firstID: UInt8 = 0x1F

    /// The second magic byte of a gzip member.
    private static let secondID: UInt8 = 0x8B

    /// The compression method: deflate.
    private static let deflate: UInt8 = 0x08

    /// The operating system byte: unknown.
    private static let unknownSystem: UInt8 = 0xFF

    /// The header: the magic bytes, deflate, no flags, no time, no extra flags, and an unknown
    /// operating system.
    private static let header: [UInt8] = [
        firstID, secondID, deflate, 0x00, 0, 0, 0, 0, 0x00, unknownSystem,
    ]

    /// The polynomial of CRC-32, reversed, as gzip uses it.
    private static let polynomial: UInt32 = 0xEDB8_8320

    /// How many entries the CRC table has: one for each byte.
    private static let tableSize = 256

    /// How many bits a byte has.
    private static let bitsInByte = 8

    /// The mask of one byte.
    private static let byteMask: UInt32 = 0xFF

    /// The CRC-32 of each byte.
    private static let table: [UInt32] = (0..<tableSize).map { index in
        var crc = UInt32(index)
        for _ in 0..<bitsInByte {
            crc = crc & 1 == 1 ? (crc >> 1) ^ polynomial : crc >> 1
        }
        return crc
    }

    /// Compresses bytes into a gzip file's bytes.
    ///
    /// - Parameter data: The bytes.
    /// - Returns: The gzip member.
    /// - Throws: `PipelineError.writeFailed` when the bytes cannot be deflated.
    internal static func gzip(_ data: Data) throws(PipelineError) -> Data {
        let deflated: Data
        do {
            // Apple's zlib coder writes a raw deflate stream (RFC 1951), as gzip wants.
            // Data has no deflate method of its own; NSData's is Foundation's only one.
            let bridged = data as NSData  // swiftlint:disable:this legacy_objc_type
            deflated = try bridged.compressed(using: .zlib) as Data
        } catch {
            throw .writeFailed(path: "gzip", reason: error.localizedDescription)
        }
        var result = Data(header)
        result.append(deflated)
        result.append(littleEndian(crc32(of: data)))
        result.append(littleEndian(UInt32(truncatingIfNeeded: data.count)))
        return result
    }

    /// The CRC-32 of bytes, as gzip's trailer holds it.
    ///
    /// - Parameter data: The bytes.
    /// - Returns: The CRC-32.
    internal static func crc32(of data: Data) -> UInt32 {
        var crc: UInt32 = ~0
        for byte in data {
            crc = table[Int((crc ^ UInt32(byte)) & byteMask)] ^ (crc >> bitsInByte)
        }
        return ~crc
    }

    /// Four bytes, least significant first.
    ///
    /// - Parameter value: The value.
    /// - Returns: Its bytes.
    private static func littleEndian(_ value: UInt32) -> Data {
        withUnsafeBytes(of: value.littleEndian) { Data($0) }
    }
}
