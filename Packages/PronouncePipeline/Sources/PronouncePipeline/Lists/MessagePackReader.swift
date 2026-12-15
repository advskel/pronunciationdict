/// Reads the part of MessagePack that the word frequency list uses (D-115).
///
/// That is lists, maps with text keys, texts, and whole numbers that are not negative. Any other
/// type is refused.
internal struct MessagePackReader {
    /// The first byte of a fixed list, whose low four bits hold its length.
    private static let fixArray: ClosedRange<UInt8> = 0x90...0x9f

    /// The first byte of a fixed map, whose low four bits hold its length.
    private static let fixMap: ClosedRange<UInt8> = 0x80...0x8f

    /// The first byte of a fixed text, whose low five bits hold its length.
    private static let fixString: ClosedRange<UInt8> = 0xa0...0xbf

    /// The bytes of a small whole number, which is its own value.
    private static let fixInteger: ClosedRange<UInt8> = 0x00...0x7f

    /// The mask of a fixed list's or map's length.
    private static let fourBits: UInt8 = 0x0f

    /// The mask of a fixed text's length.
    private static let fiveBits: UInt8 = 0x1f

    /// A whole number of one byte.
    private static let uint8: UInt8 = 0xcc

    /// A whole number of two bytes.
    private static let uint16: UInt8 = 0xcd

    /// A whole number of four bytes.
    private static let uint32: UInt8 = 0xce

    /// A text whose length takes one byte.
    private static let str8: UInt8 = 0xd9

    /// A text whose length takes two bytes.
    private static let str16: UInt8 = 0xda

    /// A text whose length takes four bytes.
    private static let str32: UInt8 = 0xdb

    /// A list whose length takes two bytes.
    private static let array16: UInt8 = 0xdc

    /// A list whose length takes four bytes.
    private static let array32: UInt8 = 0xdd

    /// A map whose length takes two bytes.
    private static let map16: UInt8 = 0xde

    /// The length in bytes of a list's or map's length after its type byte, for array16 and
    /// map16; array32's is twice as long.
    private static let shortLength = 2

    /// How far each byte of a big-endian number shifts.
    private static let byteBits = 8

    /// The deepest nesting of lists and maps read.
    ///
    /// wordfreq's file nests two deep. A deeper document is refused rather than overflowing the
    /// stack (REQ-PIPE-3, R1-36).
    private static let deepestNesting = 32

    /// The bytes.
    private let bytes: [UInt8]

    /// Where the next value starts.
    private var position = 0

    /// Prepares to read bytes.
    ///
    /// - Parameter bytes: The document.
    private init(bytes: [UInt8]) {
        self.bytes = bytes
    }

    /// Reads a document that holds one value.
    ///
    /// - Parameter bytes: The document.
    /// - Returns: The value.
    /// - Throws: `MessagePackError` when the document is not one value of the supported types.
    internal static func read(_ bytes: [UInt8]) throws(MessagePackError) -> MessagePackValue {
        var reader = Self(bytes: bytes)
        let value = try reader.value(depth: 0)
        guard reader.position == bytes.count else {
            throw .trailingBytes
        }
        return value
    }

    /// Reads the next value.
    ///
    /// - Parameter depth: How many lists and maps hold it.
    /// - Returns: The value.
    /// - Throws: `MessagePackError`, `.tooDeep` past `deepestNesting`.
    private mutating func value(depth: Int) throws(MessagePackError) -> MessagePackValue {
        guard depth <= Self.deepestNesting else {
            throw .tooDeep
        }
        let first = try number(ofLength: 1)
        let byte = UInt8(first)
        switch byte {
        case Self.fixInteger:
            return .integer(first)

        case Self.fixArray:
            return try array(count: Int(byte & Self.fourBits), depth: depth)

        case Self.fixMap:
            return try map(count: Int(byte & Self.fourBits), depth: depth)

        case Self.fixString:
            return try string(length: Int(byte & Self.fiveBits))

        case Self.uint8, Self.uint16, Self.uint32:
            return .integer(try number(ofLength: 1 << Int(byte - Self.uint8)))

        case Self.str8, Self.str16, Self.str32:
            return try string(length: number(ofLength: 1 << Int(byte - Self.str8)))

        case Self.array16, Self.array32:
            return try array(
                count: number(ofLength: Self.shortLength << Int(byte - Self.array16)),
                depth: depth)

        case Self.map16:
            return try map(count: number(ofLength: Self.shortLength), depth: depth)

        default:
            throw .unsupported(byte)
        }
    }

    /// Reads a big-endian whole number.
    ///
    /// - Parameter length: Its length in bytes.
    /// - Returns: The number.
    /// - Throws: `MessagePackError.truncated` past the end.
    private mutating func number(ofLength length: Int) throws(MessagePackError) -> Int {
        guard position + length <= bytes.count else {
            throw .truncated
        }
        let value = bytes[position..<position + length].reduce(0) { total, byte in
            total << Self.byteBits | Int(byte)
        }
        position += length
        return value
    }

    /// Reads a text's bytes.
    ///
    /// - Parameter length: Its length in bytes.
    /// - Returns: The text.
    /// - Throws: `MessagePackError.truncated` or `.badText`.
    private mutating func string(length: Int) throws(MessagePackError) -> MessagePackValue {
        guard position + length <= bytes.count else {
            throw .truncated
        }
        guard let text = String(validating: bytes[position..<position + length], as: UTF8.self)
        else {
            throw .badText
        }
        position += length
        return .string(text)
    }

    /// Reads a list's values.
    ///
    /// - Parameters:
    ///   - count: How many.
    ///   - depth: How many lists and maps hold the list.
    /// - Returns: The list.
    /// - Throws: `MessagePackError`.
    private mutating func array(count: Int, depth: Int) throws(MessagePackError)
        -> MessagePackValue
    {
        var values: [MessagePackValue] = []
        for _ in 0..<count {
            values.append(try value(depth: depth + 1))
        }
        return .array(values)
    }

    /// Reads a map's pairs.
    ///
    /// - Parameters:
    ///   - count: How many.
    ///   - depth: How many lists and maps hold the map.
    /// - Returns: The map.
    /// - Throws: `MessagePackError`, `.badKey` for a key that is not a text.
    private mutating func map(count: Int, depth: Int) throws(MessagePackError)
        -> MessagePackValue
    {
        var pairs: [String: MessagePackValue] = [:]
        for _ in 0..<count {
            guard case .string(let key) = try value(depth: depth + 1) else {
                throw .badKey
            }
            pairs[key] = try value(depth: depth + 1)
        }
        return .map(pairs)
    }
}
