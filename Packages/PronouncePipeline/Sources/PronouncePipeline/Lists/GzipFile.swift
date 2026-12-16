import Foundation

/// Reads a gzip file (RFC 1952), as the word frequency list is one (D-115).
internal enum GzipFile {
    /// What a gzip member's header looks like from some offset.
    internal enum Header: Equatable {
        /// The header is whole, and the deflate data begins at this offset.
        case body(start: Int)

        /// More bytes are needed to see the whole header.
        case incomplete

        /// The bytes are not a gzip member of deflate data.
        case notGzip
    }

    /// The first byte of every gzip file.
    private static let firstID: UInt8 = 0x1f

    /// The second byte of every gzip file.
    private static let secondID: UInt8 = 0x8b

    /// The method byte of deflate, the only one gzip defines.
    private static let deflate: UInt8 = 0x08

    /// The three bytes a gzip file of deflate data starts with.
    private static let magic = [firstID, secondID, deflate]

    /// The length of the fixed header.
    private static let headerLength = 10

    /// The length of the trailer: the CRC-32, then the size once inflated.
    private static let trailerLength = 8

    /// Where the flags stand in the header.
    private static let flagsOffset = 3

    /// The flag of a header CRC, two bytes after the other fields.
    private static let headerCRCFlag: UInt8 = 0x02

    /// The flag of an extra field, its length first.
    private static let extraFlag: UInt8 = 0x04

    /// The flag of a file name, ended by a zero byte.
    private static let nameFlag: UInt8 = 0x08

    /// The flag of a comment, ended by a zero byte.
    private static let commentFlag: UInt8 = 0x10

    /// The length of the header CRC and of the extra field's length.
    private static let shortLength = 2

    /// How far each byte of a little-endian number shifts.
    private static let byteBits = 8

    /// The length of a gzip member's trailer: its CRC-32, then its size once inflated.
    internal static var trailerSize: Int { trailerLength }

    /// Inflates a gzip file of one member.
    ///
    /// - Parameter data: The file's bytes.
    /// - Returns: The inflated bytes, or nil when the file is not gzip or is damaged.
    internal static func inflate(_ data: Data) -> Data? {
        let bytes = [UInt8](data)
        guard bytes.count >= headerLength + trailerLength,
            case .body(let start) = header(in: bytes, from: 0)
        else {
            return nil
        }
        let end = bytes.count - trailerLength
        guard start <= end else {
            return nil
        }
        let size = (0..<MemoryLayout<UInt32>.size).reduce(0) { total, index in
            total | Int(bytes[end + MemoryLayout<UInt32>.size + index]) << (byteBits * index)
        }
        return Inflater.inflate(Array(bytes[start..<end]), size: size)
    }

    /// Reads a gzip member's header (RFC 1952) from an offset.
    ///
    /// - Parameters:
    ///   - bytes: The bytes read so far.
    ///   - offset: Where the member starts.
    /// - Returns: Where its deflate data begins, or that more bytes are needed, or that it is not
    ///   gzip.
    internal static func header(in bytes: [UInt8], from offset: Int) -> Header {
        let available = bytes.count - offset
        guard available >= headerLength else {
            // Compare only as many bytes as both have: more than the magic may be at hand.
            let compared = min(available, magic.count)
            let seen = Array(bytes[offset..<(offset + compared)])
            return Array(magic.prefix(compared)) == seen ? .incomplete : .notGzip
        }
        guard Array(bytes[offset..<offset + magic.count]) == magic else {
            return .notGzip
        }
        let flags = bytes[offset + flagsOffset]
        var start = offset + headerLength
        if flags & extraFlag != 0 {
            guard start + shortLength <= bytes.count else {
                return .incomplete
            }
            start += shortLength + (Int(bytes[start]) | Int(bytes[start + 1]) << byteBits)
        }
        for flag in [nameFlag, commentFlag] where flags & flag != 0 {
            guard let end = bytes[min(start, bytes.count)...].firstIndex(of: 0) else {
                return .incomplete
            }
            start = end + 1
        }
        if flags & headerCRCFlag != 0 {
            start += shortLength
        }
        return start <= bytes.count ? .body(start: start) : .incomplete
    }
}
