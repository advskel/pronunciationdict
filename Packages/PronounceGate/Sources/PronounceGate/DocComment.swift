internal import SwiftSyntax

/// What a declaration's doc comment says, as far as the doc-comment rule needs (REQ-DEV-4).
///
/// An entry counts only if text follows its colon on the same line, and the comment needs a
/// summary before its first entry (R4-18).
internal struct DocComment {
    /// The marks that open and close a block doc comment, which are not its text.
    private static let blockMarks = (open: "/**", close: "*/")

    /// The mark of an entry or a callout, such as `- Returns:` or `- Note:`.
    private static let entryMark = "- "

    /// The start of an entry for one parameter.
    private static let parameterTag = "- parameter "

    /// The line that starts the section that lists the parameters.
    private static let parametersTag = "- parameters:"

    /// The start of the entry for the return value.
    private static let returnsTag = "- returns:"

    /// The start of the entry for the thrown errors.
    private static let throwsTag = "- throws:"

    /// Whether the comment has an entry for the return value.
    internal private(set) var hasReturns = false

    /// Whether the comment has a summary: text before its first entry (REQ-DEV-4, R4-18).
    internal private(set) var hasSummary = false

    /// Whether the comment has any text at all.
    internal private(set) var hasText = false

    /// Whether the comment has an entry for the thrown errors.
    internal private(set) var hasThrows = false

    /// The names of the parameters the comment has entries for, in the comment's order.
    internal private(set) var parameters: [String] = []

    /// The indent of the line `- Parameters:` while the lines being read are inside its list,
    /// otherwise `nil`.
    private var parametersIndent: Int?

    /// Reads the doc comment that stands right before a declaration.
    ///
    /// - Parameter trivia: The trivia before the declaration's first token.
    internal init(trivia: Trivia) {
        self.init(lines: Self.lines(of: trivia))
    }

    /// Reads a doc comment from its lines.
    ///
    /// - Parameter lines: The comment's lines, without their `///`.
    internal init(lines: [String]) {
        for line in lines {
            read(line)
        }
    }

    /// Collects the lines of the doc comment that stands right before a declaration.
    ///
    /// A blank line ends a comment, so only the last run of doc-comment lines counts.
    ///
    /// - Parameter trivia: The trivia before the declaration's first token.
    /// - Returns: The comment's lines, without their `///`.
    private static func lines(of trivia: Trivia) -> [String] {
        var lines: [String] = []
        for piece in trivia.pieces {
            switch piece {
            case .docLineComment(let text):
                lines.append(String(text.dropFirst("///".count)))

            case .docBlockComment(let text):
                lines += blockLines(of: text)

            case .newlines(let count) where count > 1:
                lines = []

            case .carriageReturnLineFeeds(let count) where count > 1:
                lines = []

            default:
                break
            }
        }
        return lines
    }

    /// Takes the text out of a block doc comment: its marks are not text (R4-18).
    ///
    /// - Parameter text: The comment, from `/**` to `*/`.
    /// - Returns: The comment's lines, without the marks or a `*` that starts a line.
    private static func blockLines(of text: String) -> [String] {
        var body = Substring(text)
        if body.hasPrefix(blockMarks.open) {
            body = body.dropFirst(blockMarks.open.count)
        }
        if body.hasSuffix(blockMarks.close) {
            body = body.dropLast(blockMarks.close.count)
        }
        return body.split(separator: "\n", omittingEmptySubsequences: false).map { line in
            let trimmed = line.drop { $0 == " " || $0 == "\t" }
            return trimmed.hasPrefix("*") ? String(trimmed.dropFirst()) : String(line)
        }
    }

    /// Takes the name out of a parameter entry such as `name: What it is.`.
    ///
    /// - Parameter entry: The entry, after its tag or its dash.
    /// - Returns: The name, or `nil` if no text follows the colon.
    private static func parameterName(in entry: Substring) -> String? {
        guard let colon = entry.firstIndex(of: ":") else {
            return nil
        }
        let name = entry[..<colon].trimmingCharacters(in: .whitespaces)
        let text = entry[entry.index(after: colon)...].trimmingCharacters(in: .whitespaces)
        if name.isEmpty || text.isEmpty {
            return nil
        }
        return name.trimmingCharacters(in: ["`"])
    }

    /// Whether text follows a tag on its line.
    ///
    /// - Parameters:
    ///   - tag: The tag the line starts with.
    ///   - line: The line, trimmed.
    /// - Returns: `true` if the entry is not empty.
    private static func hasText(after tag: String, in line: String) -> Bool {
        !line.dropFirst(tag.count).trimmingCharacters(in: .whitespaces).isEmpty
    }

    /// Reads one line of the comment.
    ///
    /// - Parameter line: The line, without its `///`.
    private mutating func read(_ line: String) {
        let trimmed = line.trimmingCharacters(in: .whitespaces)
        let lowercased = trimmed.lowercased()
        if trimmed.isEmpty {
            return
        }
        if !hasText {
            hasSummary = !trimmed.hasPrefix(Self.entryMark)
        }
        hasText = true
        let indent = line.prefix { $0 == " " || $0 == "\t" }.count
        // A callout such as `- Note:`, at the list's own indent or less, ends the list of
        // parameters (R4-19).
        if let parametersIndent, trimmed.hasPrefix(Self.entryMark), indent <= parametersIndent {
            self.parametersIndent = nil
        }
        if lowercased == Self.parametersTag {
            parametersIndent = indent
        } else if lowercased.hasPrefix(Self.parameterTag) {
            add(parameter: Self.parameterName(in: trimmed.dropFirst(Self.parameterTag.count)))
        } else if lowercased.hasPrefix(Self.returnsTag) {
            parametersIndent = nil
            hasReturns = hasReturns || Self.hasText(after: Self.returnsTag, in: trimmed)
        } else if lowercased.hasPrefix(Self.throwsTag) {
            parametersIndent = nil
            hasThrows = hasThrows || Self.hasText(after: Self.throwsTag, in: trimmed)
        } else if parametersIndent != nil, trimmed.hasPrefix(Self.entryMark) {
            add(parameter: Self.parameterName(in: trimmed.dropFirst(Self.entryMark.count)))
        }
    }

    /// Records a parameter entry.
    ///
    /// - Parameter parameter: The parameter's name, or `nil` for an entry without text.
    private mutating func add(parameter: String?) {
        if let parameter {
            parameters.append(parameter)
        }
    }
}
