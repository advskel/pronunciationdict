import Foundation
import PronounceKit

/// How one reference writes its pronunciations, read from the table kept beside it in the private
/// folder (REQ-EVAL-7, D-445): the project holds no symbol and no shorthand of either (`09` §2).
internal struct ReferenceTable: Sendable {
    /// The value of `words` that says a phrase's words are separated by spaces.
    private static let wordsApart = "apart"

    /// The reference's file name.
    internal let file: String

    /// Which reference it is.
    internal let place: ReferencePlace

    /// The symbols and marks of its forms.
    internal let notation: ReferenceNotation

    /// Its labels, by their text.
    internal let labels: [String: ReferenceLabel]

    /// Whether a phrase's words are separated by spaces.
    internal let separatesWords: Bool

    /// Every directive's lines, each its values.
    private let values: [ReferenceDirective: [[String]]]

    /// Reads a table.
    ///
    /// - Parameters:
    ///   - text: The table's text.
    ///   - path: Its path, for errors.
    /// - Throws: `PipelineError.unreadableFile` naming the line that breaks a rule or the
    ///   directive that is missing.
    internal init(text: String, path: String) throws(PipelineError) {
        var read: [ReferenceDirective: [[String]]] = [:]
        for (index, line) in text.fileLines.enumerated()
        where !line.isEmpty && !line.hasPrefix(PipelineConstants.referenceCommentMark) {
            let fields = line.split(separator: "\t", omittingEmptySubsequences: false)
                .map(String.init)
            guard let directive = ReferenceDirective(rawValue: fields[0]),
                fields.count == directive.valueCount + 1, !fields.contains("")
            else {
                throw .unreadableFile(file: path, reason: "line \(index + 1) is no directive")
            }
            read[directive, default: []].append(Array(fields.dropFirst()))
        }
        for directive in ReferenceDirective.allCases
        where directive.isNeeded && read[directive] == nil {
            throw .unreadableFile(file: path, reason: "it has no line \(directive.rawValue)")
        }
        guard let named = read[.place]?.first?.first.flatMap(ReferencePlace.init(name:)) else {
            throw .unreadableFile(file: path, reason: "its place is neither first nor second")
        }
        var namedLabels: [String: ReferenceLabel] = [:]
        for fields in read[.label] ?? [] {
            guard let label = ReferenceLabel(code: fields[1]) else {
                throw .unreadableFile(file: path, reason: "no label is called \(fields[1])")
            }
            namedLabels[fields[0]] = label
        }
        place = named
        labels = namedLabels
        file = read[.file]?.first?.first ?? ""
        separatesWords = read[.wordSpacing]?.first == [Self.wordsApart]
        notation = try ReferenceNotation(values: read, path: path)
        values = read
    }

    /// The first value of each line of a directive.
    ///
    /// - Parameter directive: The directive.
    /// - Returns: The values, in the table's order.
    internal func texts(_ directive: ReferenceDirective) -> [String] {
        (values[directive] ?? []).compactMap(\.first)
    }
}
