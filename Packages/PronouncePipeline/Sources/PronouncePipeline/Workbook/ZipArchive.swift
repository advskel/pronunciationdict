import Compression
import Foundation

/// Reads the members of a zip file, as an Excel workbook is one (D-96).
///
/// It reads the central directory and supports members stored or compressed with deflate, which
/// is all a workbook uses, through Apple's Compression framework. It does not support ZIP64.
internal struct ZipArchive {
    /// Where each field stands in the records, counted in bytes from the record's start.
    private enum Offset {
        /// End record: the number of entries.
        static let entryCount = 10

        /// End record: where the central directory starts.
        static let directoryStart = 16

        /// Central header: the method.
        static let method = 10

        /// Central header: the compressed size.
        static let compressedSize = 20

        /// Central header: the size once read.
        static let size = 24

        /// Central header: the length of the name.
        static let nameLength = 28

        /// Central header: the length of the extra field.
        static let extraLength = 30

        /// Central header: the length of the comment.
        static let commentLength = 32

        /// Central header: where the member's local header is.
        static let localHeader = 42

        /// Local header: the length of the name.
        static let localNameLength = 26

        /// Local header: the length of the extra field.
        static let localExtraLength = 28
    }

    /// The signature of the end-of-central-directory record.
    private static let endSignature: UInt32 = 0x0605_4b50

    /// The signature of a central directory header.
    private static let centralSignature: UInt32 = 0x0201_4b50

    /// The signature of a local file header.
    private static let localSignature: UInt32 = 0x0403_4b50

    /// The length of the end-of-central-directory record without its comment.
    private static let endLength = 22

    /// The longest comment a zip file may end with.
    private static let longestComment = 0xFFFF

    /// The length of a central directory header before its name.
    private static let centralLength = 46

    /// The length of a local file header before its name.
    private static let localLength = 30

    /// The method of a stored member.
    private static let stored: UInt16 = 0

    /// The method of a member compressed with deflate.
    private static let deflated: UInt16 = 8

    /// The bits in a byte.
    private static let byteBits = 8

    /// The bytes in a 16-bit number, and its bits.
    private static let halfWord = (bytes: 2, bits: 16)

    /// The value that marks a ZIP64 size or offset.
    private static let zip64Marker: UInt32 = 0xFFFF_FFFF

    /// The archive's bytes.
    private let data: Data

    /// Each member's directory entry, by name.
    private let entries: [String: ZipEntry]

    /// Reads an archive's central directory.
    ///
    /// - Parameter data: The archive's bytes.
    /// - Throws: `ZipError` when it is not a zip file this reader supports.
    internal init(data: Data) throws(ZipError) {
        self.data = data
        let bytes = [UInt8](data)
        guard let end = Self.endRecord(in: bytes) else {
            throw .notAZipFile
        }
        let count = Int(Self.uint16(bytes, end + Offset.entryCount))
        var position = Int(Self.uint32(bytes, end + Offset.directoryStart))
        var found: [String: ZipEntry] = [:]
        for _ in 0..<count {
            guard position + Self.centralLength <= bytes.count,
                Self.uint32(bytes, position) == Self.centralSignature
            else {
                throw .damaged
            }
            let nameLength = Int(Self.uint16(bytes, position + Offset.nameLength))
            let nameStart = position + Self.centralLength
            guard nameStart + nameLength <= bytes.count else {
                throw .damaged
            }
            let nameBytes = bytes[nameStart..<(nameStart + nameLength)]
            guard let name = String(bytes: nameBytes, encoding: .utf8) else {
                throw .unsupported("a member name that is not UTF-8")
            }
            let packed = Self.uint32(bytes, position + Offset.compressedSize)
            let full = Self.uint32(bytes, position + Offset.size)
            let start = Self.uint32(bytes, position + Offset.localHeader)
            guard ![packed, full, start].contains(Self.zip64Marker) else {
                throw .unsupported("ZIP64")
            }
            let method = Self.uint16(bytes, position + Offset.method)
            found[name] = ZipEntry(
                method: method, packedSize: Int(packed), size: Int(full), localHeader: Int(start))
            position =
                nameStart + nameLength
                + Int(Self.uint16(bytes, position + Offset.extraLength))
                + Int(Self.uint16(bytes, position + Offset.commentLength))
        }
        entries = found
    }

    /// Finds the end-of-central-directory record, searching back from the end.
    ///
    /// - Parameter bytes: The archive's bytes.
    /// - Returns: Where the record starts, or nil when there is none.
    private static func endRecord(in bytes: [UInt8]) -> Int? {
        guard bytes.count >= endLength else {
            return nil
        }
        let lowest = max(0, bytes.count - endLength - longestComment)
        var position = bytes.count - endLength
        while position >= lowest {
            if uint32(bytes, position) == endSignature {
                return position
            }
            position -= 1
        }
        return nil
    }

    /// Inflates raw deflate data.
    ///
    /// - Parameters:
    ///   - packed: The compressed bytes.
    ///   - size: The size once inflated, from the directory.
    /// - Returns: The inflated bytes.
    /// - Throws: `ZipError.damaged` when they do not inflate to that size.
    private static func inflate(_ packed: [UInt8], size: Int) throws(ZipError) -> Data {
        guard size > 0 else {
            return Data()
        }
        var output = [UInt8](repeating: 0, count: size)
        let written = output.withUnsafeMutableBufferPointer { target -> Int in
            packed.withUnsafeBufferPointer { source -> Int in
                guard let targetStart = target.baseAddress, let sourceStart = source.baseAddress
                else {
                    return 0
                }
                // COMPRESSION_ZLIB is raw deflate, as a zip member holds it.
                return compression_decode_buffer(
                    targetStart, size, sourceStart, packed.count, nil, COMPRESSION_ZLIB)
            }
        }
        guard written == size else {
            throw .damaged
        }
        return Data(output)
    }

    /// Reads a little-endian 16-bit number.
    ///
    /// - Parameters:
    ///   - bytes: The bytes.
    ///   - position: Where the number starts.
    /// - Returns: The number, or 0 past the end.
    private static func uint16(_ bytes: [UInt8], _ position: Int) -> UInt16 {
        guard position >= 0, position + 1 < bytes.count else {
            return 0
        }
        return UInt16(bytes[position]) | UInt16(bytes[position + 1]) << byteBits
    }

    /// Reads a little-endian 32-bit number.
    ///
    /// - Parameters:
    ///   - bytes: The bytes.
    ///   - position: Where the number starts.
    /// - Returns: The number, or 0 past the end.
    private static func uint32(_ bytes: [UInt8], _ position: Int) -> UInt32 {
        UInt32(uint16(bytes, position))
            | UInt32(uint16(bytes, position + halfWord.bytes)) << halfWord.bits
    }

    /// Reads one member.
    ///
    /// - Parameter name: The member's path in the archive, such as `xl/sharedStrings.xml`.
    /// - Returns: Its bytes.
    /// - Throws: `ZipError.missingMember`, `.damaged`, or `.unsupported`.
    internal func member(_ name: String) throws(ZipError) -> Data {
        guard let entry = entries[name] else {
            throw .missingMember(name)
        }
        let bytes = [UInt8](data)
        let header = entry.localHeader
        guard header + Self.localLength <= bytes.count,
            Self.uint32(bytes, header) == Self.localSignature
        else {
            throw .damaged
        }
        let start =
            header + Self.localLength
            + Int(Self.uint16(bytes, header + Offset.localNameLength))
            + Int(Self.uint16(bytes, header + Offset.localExtraLength))
        guard start + entry.packedSize <= bytes.count else {
            throw .damaged
        }
        let packed = Array(bytes[start..<(start + entry.packedSize)])
        switch entry.method {
        case Self.stored:
            return Data(packed)

        case Self.deflated:
            return try Self.inflate(packed, size: entry.size)

        default:
            throw .unsupported("compression method \(entry.method)")
        }
    }
}
