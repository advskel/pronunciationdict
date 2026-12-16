import Foundation

/// Reads the files of a gzip-compressed tar archive, as M1 saved the snapshots of the two
/// respelling sources (D-170).
///
/// It reads the ustar format that macOS writes, skipping its extended headers (`x` and `g`),
/// directories, and links: only regular files are returned. The archive is unpacked in memory;
/// VOA's is 48 MB unpacked.
internal enum TarArchive {
    /// The size of a tar block.
    private static let blockSize = 512

    /// Where a header's name is, and its length.
    private static let nameRange = 0..<100

    /// Where a header's size is, as octal digits.
    private static let sizeRange = 124..<136

    /// Where a header's type flag is.
    private static let typeOffset = 156

    /// Where a ustar header's magic is.
    private static let magicRange = 257..<262

    /// Where a ustar header's name prefix is.
    private static let prefixRange = 345..<500

    /// The ustar magic.
    private static let ustarMagic = Array("ustar".utf8)

    /// The type flags of a regular file: `0` and, in old archives, NUL.
    private static let regularTypes: Set<UInt8> = [UInt8(ascii: "0"), 0]

    /// The radix of a header's numbers.
    private static let octal = 8

    /// The digits of an octal number.
    private static let octalDigits: Set<Character> = ["0", "1", "2", "3", "4", "5", "6", "7"]

    /// The files of an archive by their paths in it.
    ///
    /// - Parameters:
    ///   - data: The compressed archive.
    ///   - file: The archive's path, for errors.
    /// - Returns: Each regular file's bytes by its path.
    /// - Throws: `PipelineError.unreadableFile` when it is not a gzip-compressed tar archive.
    internal static func files(in data: Data, file: String) throws(PipelineError)
        -> [String: Data]
    {
        guard let tar = GzipFile.inflate(data) else {
            throw .unreadableFile(file: file, reason: "not a gzip file")
        }
        let bytes = [UInt8](tar)
        var files: [String: Data] = [:]
        var offset = 0
        while offset + blockSize <= bytes.count {
            let header = Array(bytes[offset..<(offset + blockSize)])
            if header.allSatisfy({ $0 == 0 }) {
                return files
            }
            guard let size = number(in: header[sizeRange]) else {
                throw .unreadableFile(file: file, reason: "a tar header without a size")
            }
            let start = offset + blockSize
            guard start + size <= bytes.count else {
                throw .unreadableFile(file: file, reason: "a tar entry runs past the end")
            }
            if regularTypes.contains(header[typeOffset]) {
                files[path(of: header)] = Data(bytes[start..<(start + size)])
            }
            offset = start + (size + blockSize - 1) / blockSize * blockSize
        }
        throw .unreadableFile(file: file, reason: "the tar archive has no end")
    }

    /// The path a header names: its ustar prefix, if any, then its name.
    ///
    /// - Parameter header: The header block.
    /// - Returns: The path.
    private static func path(of header: [UInt8]) -> String {
        let name = text(in: header[nameRange])
        guard Array(header[magicRange]) == ustarMagic else {
            return name
        }
        let prefix = text(in: header[prefixRange])
        return prefix.isEmpty ? name : prefix + "/" + name
    }

    /// The text of a field, up to its first NUL.
    ///
    /// - Parameter field: The field's bytes.
    /// - Returns: The text.
    private static func text(in field: ArraySlice<UInt8>) -> String {
        String(bytes: field.prefix { $0 != 0 }, encoding: .utf8) ?? ""
    }

    /// The octal number of a field, written with spaces or NULs around it.
    ///
    /// Only the digits 0 to 7 count: a sign, as in "-1", or any other character refuses the
    /// field, so a size can never be negative (R2-21).
    ///
    /// - Parameter field: The field's bytes.
    /// - Returns: The number, or nil when it is not one.
    private static func number(in field: ArraySlice<UInt8>) -> Int? {
        let digits = text(in: field).trimmingCharacters(in: .whitespaces)
        guard !digits.isEmpty, digits.allSatisfy(octalDigits.contains) else {
            return nil
        }
        return Int(digits, radix: octal)
    }
}
