/// Checks that a line is exactly one JSON object, by the grammar of RFC 8259 (REQ-REC-3, R1-16).
///
/// Foundation's JSON reader is lenient: it takes a comma before `}` or `]` and a byte-order mark
/// at the start, so a record line is checked here before it is decoded. A `\u` escape of half a
/// surrogate pair is not text, so it is refused here too (R1-22).
internal struct RecordSyntax {
    /// The nesting Foundation's JSON reader follows at most; a line nested deeper is refused
    /// rather than read without end.
    private static let deepestNesting = 512

    /// The bytes JSON counts as white space: space, tab, line feed, and carriage return.
    private static let whiteSpace: Set<UInt8> = Set(" \t\n\r".utf8)

    /// The characters that may follow a backslash, other than `u`.
    private static let simpleEscapes: Set<UInt8> = Set(#""\/bfnrt"#.utf8)

    /// The first byte that may stand unescaped in a string: those below it are control
    /// characters.
    private static let firstUnescaped: UInt8 = 0x20

    /// The decimal digits.
    private static let digits: ClosedRange<UInt8> = UInt8(ascii: "0")...UInt8(ascii: "9")

    /// The hexadecimal digits, in either case.
    private static let hexDigits: Set<UInt8> = Set("0123456789abcdefABCDEF".utf8)

    /// How many hexadecimal digits a `\u` escape has.
    private static let escapeDigits = 4

    /// The radix of a `\u` escape.
    private static let hexadecimal = 16

    /// The escapes of the first half of a surrogate pair.
    private static let highSurrogates: ClosedRange<UInt32> = 0xD800...0xDBFF

    /// The escapes of the second half of a surrogate pair.
    private static let lowSurrogates: ClosedRange<UInt32> = 0xDC00...0xDFFF

    /// The line's bytes, in UTF-8.
    private let bytes: [UInt8]

    /// Where the check stands.
    private var index = 0

    /// Starts a check of a line.
    ///
    /// - Parameter line: The line.
    private init(line: String) {
        bytes = Array(line.utf8)
    }

    /// Whether a line is one JSON object, with only white space around it.
    ///
    /// - Parameter line: The line, without its newline.
    /// - Returns: True when the line follows the grammar.
    internal static func isOneObject(_ line: String) -> Bool {
        var check = Self(line: line)
        check.skipWhiteSpace()
        guard check.peek() == UInt8(ascii: "{"), check.value(depth: 0) else {
            return false
        }
        check.skipWhiteSpace()
        return check.index == check.bytes.count
    }

    /// The byte where the check stands.
    ///
    /// - Returns: The byte, or nil at the end.
    private func peek() -> UInt8? {
        index < bytes.count ? bytes[index] : nil
    }

    /// Steps over white space.
    private mutating func skipWhiteSpace() {
        while let byte = peek(), Self.whiteSpace.contains(byte) {
            index += 1
        }
    }

    /// Steps over one byte when it is the one expected.
    ///
    /// - Parameter byte: The byte expected.
    /// - Returns: True when it was there.
    private mutating func take(_ byte: UInt8) -> Bool {
        guard peek() == byte else {
            return false
        }
        index += 1
        return true
    }

    /// Steps over a run of bytes when they are the ones expected.
    ///
    /// - Parameter word: The bytes expected, such as `true`.
    /// - Returns: True when they were there.
    private mutating func take(word: String) -> Bool {
        word.utf8.allSatisfy { take($0) }
    }

    /// Checks one value.
    ///
    /// - Parameter depth: How many objects and arrays it stands in.
    /// - Returns: True when a value follows the grammar.
    private mutating func value(depth: Int) -> Bool {
        guard depth < Self.deepestNesting, let byte = peek() else {
            return false
        }
        switch byte {
        case UInt8(ascii: "{"):
            return object(depth: depth + 1)

        case UInt8(ascii: "["):
            return array(depth: depth + 1)

        case UInt8(ascii: "\""):
            return string()

        case UInt8(ascii: "t"):
            return take(word: "true")

        case UInt8(ascii: "f"):
            return take(word: "false")

        case UInt8(ascii: "n"):
            return take(word: "null")

        default:
            return number()
        }
    }

    /// Checks an object: members parted by commas, and no comma before `}`.
    ///
    /// - Parameter depth: How many objects and arrays it stands in, itself included.
    /// - Returns: True when the object follows the grammar.
    private mutating func object(depth: Int) -> Bool {
        guard take(UInt8(ascii: "{")) else {
            return false
        }
        skipWhiteSpace()
        if take(UInt8(ascii: "}")) {
            return true
        }
        repeat {
            skipWhiteSpace()
            guard string() else {
                return false
            }
            skipWhiteSpace()
            guard take(UInt8(ascii: ":")) else {
                return false
            }
            skipWhiteSpace()
            guard value(depth: depth) else {
                return false
            }
            skipWhiteSpace()
        } while take(UInt8(ascii: ","))
        return take(UInt8(ascii: "}"))
    }

    /// Checks an array: values parted by commas, and no comma before `]`.
    ///
    /// - Parameter depth: How many objects and arrays it stands in, itself included.
    /// - Returns: True when the array follows the grammar.
    private mutating func array(depth: Int) -> Bool {
        guard take(UInt8(ascii: "[")) else {
            return false
        }
        skipWhiteSpace()
        if take(UInt8(ascii: "]")) {
            return true
        }
        repeat {
            skipWhiteSpace()
            guard value(depth: depth) else {
                return false
            }
            skipWhiteSpace()
        } while take(UInt8(ascii: ","))
        return take(UInt8(ascii: "]"))
    }

    /// Checks a string: no control character, only JSON's escapes, and whole surrogate pairs.
    ///
    /// - Returns: True when the string follows the grammar.
    private mutating func string() -> Bool {
        guard take(UInt8(ascii: "\"")) else {
            return false
        }
        while let byte = peek() {
            index += 1
            switch byte {
            case UInt8(ascii: "\""):
                return true

            case UInt8(ascii: "\\"):
                guard escape() else {
                    return false
                }

            default:
                guard byte >= Self.firstUnescaped else {
                    return false
                }
            }
        }
        return false
    }

    /// Checks the escape after a backslash.
    ///
    /// - Returns: True when it is one of JSON's escapes, with a surrogate only in a whole pair.
    private mutating func escape() -> Bool {
        guard let byte = peek() else {
            return false
        }
        index += 1
        if Self.simpleEscapes.contains(byte) {
            return true
        }
        guard byte == UInt8(ascii: "u"), let code = hexCode() else {
            return false
        }
        if Self.lowSurrogates.contains(code) {
            return false
        }
        guard Self.highSurrogates.contains(code) else {
            return true
        }
        guard take(UInt8(ascii: "\\")), take(UInt8(ascii: "u")), let low = hexCode() else {
            return false
        }
        return Self.lowSurrogates.contains(low)
    }

    /// Reads the four hexadecimal digits of a `\u` escape.
    ///
    /// - Returns: The code they give, or nil when they are not four hexadecimal digits.
    private mutating func hexCode() -> UInt32? {
        guard index + Self.escapeDigits <= bytes.count else {
            return nil
        }
        let hex = bytes[index..<index + Self.escapeDigits]
        let text = String(hex.map { Character(Unicode.Scalar($0)) })
        guard hex.allSatisfy(Self.hexDigits.contains),
            let code = UInt32(text, radix: Self.hexadecimal)
        else {
            return nil
        }
        index += Self.escapeDigits
        return code
    }

    /// Checks a number: an optional minus, an integer without leading zeros, then an optional
    /// fraction and exponent.
    ///
    /// - Returns: True when the number follows the grammar.
    private mutating func number() -> Bool {
        _ = take(UInt8(ascii: "-"))
        if !take(UInt8(ascii: "0")) {
            guard let first = peek(), Self.digits.contains(first), first != UInt8(ascii: "0") else {
                return false
            }
            skipDigits()
        }
        if take(UInt8(ascii: ".")) {
            guard skipDigits() else {
                return false
            }
        }
        if take(UInt8(ascii: "e")) || take(UInt8(ascii: "E")) {
            if !take(UInt8(ascii: "+")) {
                _ = take(UInt8(ascii: "-"))
            }
            guard skipDigits() else {
                return false
            }
        }
        return true
    }

    /// Steps over a run of digits.
    ///
    /// - Returns: True when there was at least one.
    @discardableResult
    private mutating func skipDigits() -> Bool {
        let start = index
        while let byte = peek(), Self.digits.contains(byte) {
            index += 1
        }
        return index > start
    }
}
