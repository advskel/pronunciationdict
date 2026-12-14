import Foundation

/// Reads a gzip file (RFC 1952), as the word frequency list is one (D-115).
internal enum GzipFile {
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

    /// Inflates a gzip file of one member.
    ///
    /// - Parameter data: The file's bytes.
    /// - Returns: The inflated bytes, or nil when the file is not gzip or is damaged.
    internal static func inflate(_ data: Data) -> Data? {
        let bytes = [UInt8](data)
        guard bytes.count >= headerLength + trailerLength,
            Array(bytes.prefix(magic.count)) == magic
        else {
            return nil
        }
        let flags = bytes[flagsOffset]
        var start = headerLength
        if flags & extraFlag != 0 {
            guard start + shortLength <= bytes.count else {
                return nil
            }
            start += shortLength + (Int(bytes[start]) | Int(bytes[start + 1]) << byteBits)
        }
        for flag in [nameFlag, commentFlag] where flags & flag != 0 {
            guard let end = bytes[min(start, bytes.count)...].firstIndex(of: 0) else {
                return nil
            }
            start = end + 1
        }
        if flags & headerCRCFlag != 0 {
            start += shortLength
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
}
