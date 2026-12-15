/// Why a MessagePack document cannot be read (D-115).
internal enum MessagePackError: Error, Equatable, CustomStringConvertible {
    /// A map key that is not a text.
    case badKey

    /// A text that is not UTF-8.
    case badText

    /// Lists and maps nested deeper than the reader goes (R1-36).
    case tooDeep

    /// Bytes are left after the value.
    case trailingBytes

    /// The document ends inside a value.
    case truncated

    /// A type this reader does not read: its first byte.
    case unsupported(UInt8)

    /// The base a type's byte is written in.
    private static let hexadecimal = 16

    /// The reason in plain words.
    internal var description: String {
        switch self {
        case .truncated:
            "the MessagePack data ends inside a value"

        case .unsupported(let byte):
            "the MessagePack type 0x\(String(byte, radix: Self.hexadecimal)) is not supported"

        case .badText:
            "a MessagePack text is not UTF-8"

        case .badKey:
            "a MessagePack map key is not a text"

        case .trailingBytes:
            "bytes are left after the MessagePack value"

        case .tooDeep:
            "the MessagePack data nests lists and maps too deeply"
        }
    }
}
