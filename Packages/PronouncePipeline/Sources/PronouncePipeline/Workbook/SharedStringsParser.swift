import Foundation

/// Collects a workbook's shared text: one string for each `<si>`, joining its `<t>` runs and
/// leaving out phonetic guides (`<rPh>`).
internal final class SharedStringsParser: NSObject, XMLParserDelegate {
    /// The strings, in order.
    internal private(set) var strings: [String] = []

    /// The string being read.
    private var current = ""

    /// Whether the parser is inside a `<t>` whose text counts.
    private var isInText = false

    /// Whether the parser is inside a phonetic guide.
    private var isInPhonetic = false

    // XMLParserDelegate fixes this signature, so some of its parameters go unused.
    /// Notes the start of an element.
    ///
    /// - Parameters:
    ///   - parser: The parser.
    ///   - elementName: The element's name.
    ///   - namespaceURI: Its namespace.
    ///   - qName: Its qualified name.
    ///   - attributeDict: Its attributes.
    internal func parser(
        _ parser: XMLParser,  // swiftlint:disable:this unused_parameter
        didStartElement elementName: String,
        namespaceURI: String?,  // swiftlint:disable:this unused_parameter
        qualifiedName qName: String?,  // swiftlint:disable:this unused_parameter
        attributes attributeDict: [String: String]  // swiftlint:disable:this unused_parameter
    ) {
        switch elementName {
        case "si":
            current = ""

        case "rPh":
            isInPhonetic = true

        case "t":
            isInText = !isInPhonetic

        default:
            break
        }
    }

    // XMLParserDelegate fixes this signature, so some of its parameters go unused.
    /// Notes the end of an element.
    ///
    /// - Parameters:
    ///   - parser: The parser.
    ///   - elementName: The element's name.
    ///   - namespaceURI: Its namespace.
    ///   - qName: Its qualified name.
    internal func parser(
        _ parser: XMLParser,  // swiftlint:disable:this unused_parameter
        didEndElement elementName: String,
        namespaceURI: String?,  // swiftlint:disable:this unused_parameter
        qualifiedName qName: String?  // swiftlint:disable:this unused_parameter
    ) {
        switch elementName {
        case "si":
            strings.append(current)

        case "rPh":
            isInPhonetic = false

        case "t":
            isInText = false

        default:
            break
        }
    }

    // XMLParserDelegate fixes this signature, so some of its parameters go unused.
    /// Keeps the text of a counted `<t>`.
    ///
    /// - Parameters:
    ///   - parser: The parser.
    ///   - string: The text.
    internal func parser(
        _ parser: XMLParser,  // swiftlint:disable:this unused_parameter
        foundCharacters string: String
    ) {
        if isInText {
            current += string
        }
    }

    /// Ends the parser's life; it holds nothing to release.
    deinit {
        // Nothing to release.
    }
}
