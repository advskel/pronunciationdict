import Foundation

/// The metadata of an AmEPD comment, `@@{ JSON }@@` followed by free text (`05` §3).
///
/// Only the fields the rules read are kept: `usage` (`05` §3), `name` (D-99), and `lang`
/// (D-100). Each may be one text or a list. Everything else, such as `root` and the free text, is
/// ignored, and so is a plain comment without metadata.
internal struct AmEPDComment: Equatable {
    /// The mark that opens the metadata.
    private static let opening = "@@{"

    /// The mark that closes it.
    private static let closing = "}@@"

    /// The usage values, each a `usage:<text>` tag.
    internal let usages: [String]

    /// The name marks, such as `family` or `place/city`.
    internal let names: [String]

    /// The language marks, such as `en-GB` or `ga`.
    internal let languages: [String]

    /// Reads a comment's metadata, empty for a plain comment.
    ///
    /// It fails when the metadata is not a JSON object of texts and lists of texts.
    ///
    /// - Parameter comment: The text after `#`, or nil for a line without one.
    internal init?(_ comment: String?) {
        guard let comment, comment.hasPrefix(Self.opening),
            let end = comment.range(of: Self.closing)
        else {
            self.init(usages: [], names: [], languages: [])
            return
        }
        // The JSON runs from the opening brace to the closing one, the marks' `@@` left out.
        let braceOffset = Self.opening.count - 1
        let json = comment[
            comment.index(comment.startIndex, offsetBy: braceOffset)...end.lowerBound]
        guard let object = try? JSONSerialization.jsonObject(with: Data(json.utf8)),
            let fields = object as? [String: Any],
            let marks = try? (
                usage: Self.texts(fields["usage"]), name: Self.texts(fields["name"]),
                lang: Self.texts(fields["lang"])
            )
        else {
            return nil
        }
        self.init(usages: marks.usage, names: marks.name, languages: marks.lang)
    }

    /// Makes metadata from its fields.
    ///
    /// - Parameters:
    ///   - usages: The usage values.
    ///   - names: The name marks.
    ///   - languages: The language marks.
    internal init(usages: [String], names: [String], languages: [String]) {
        self.usages = usages
        self.names = names
        self.languages = languages
    }

    /// Reads a field that is absent, one text, or a list of texts.
    ///
    /// - Parameter value: The field's value.
    /// - Returns: The texts, empty when absent.
    /// - Throws: `RejectReason.malformedRow` for any other value.
    private static func texts(_ value: Any?) throws(RejectReason) -> [String] {
        switch value {
        case nil:
            return []

        case let text as String:
            return [text]

        case let list as [String]:
            return list

        default:
            throw .malformedRow
        }
    }
}
