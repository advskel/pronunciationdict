import Foundation

/// Wiktionary's definitions of the split words, for the lines that ask for an explainer
/// (REQ-REV-13).
internal struct WordDefinitions: Sendable {
    /// One word's line of the file.
    private struct Line: Decodable {
        /// The word.
        let spelling: String

        /// Its definitions.
        let definitions: [WordDefinition]
    }

    /// No definitions.
    internal static let empty = Self([:])

    /// The definitions, by the word's exact spelling.
    private let bySpelling: [ExactText: [WordDefinition]]

    /// Holds definitions.
    ///
    /// - Parameter definitions: The definitions, by spelling.
    internal init(_ definitions: [String: [WordDefinition]]) {
        bySpelling = Dictionary(
            definitions.map { (ExactText($0), $1) }
        ) { first, _ in first }
    }

    /// Reads the file of definitions.
    ///
    /// - Parameters:
    ///   - url: The file, which may be missing: the lines then have no definitions.
    ///   - path: Its path from the repository's folder, for errors.
    /// - Returns: The definitions.
    /// - Throws: `PipelineError` when it cannot be read.
    internal static func read(_ url: URL, path: String) throws(PipelineError) -> Self {
        guard FileManager.default.fileExists(atPath: url.path) else {
            return empty
        }
        let lines: [Line] = try CategoryLines.read(url, path: path)
        return Self(Dictionary(lines.map { ($0.spelling, $0.definitions) }) { $0 + $1 })
    }

    /// A definition as a line gives it: one line without a vertical bar, cut when it is long.
    ///
    /// - Parameter gloss: The definition.
    /// - Returns: The text.
    private static func shortened(_ gloss: String) -> String {
        let lines = gloss.replacing("|", with: "/").split(whereSeparator: \.isNewline)
        let plain = lines.joined(separator: " ")
        return plain.count <= PipelineConstants.longestDefinition
            ? plain : plain.prefix(PipelineConstants.longestDefinition) + "…"
    }

    /// What a line says of a word: the first definitions of each part of speech.
    ///
    /// - Parameter spelling: The word.
    /// - Returns: The text, such as "noun: where one lives; verb: to speak to"; empty for none.
    internal func text(for spelling: String) -> String {
        let definitions = bySpelling[ExactText(spelling)] ?? []
        var parts: [String] = []
        for definition in definitions where !parts.contains(definition.part) {
            parts.append(definition.part)
        }
        let told = parts.map { part in
            let glosses = definitions.filter { $0.part == part }.map { Self.shortened($0.gloss) }
            let shown = glosses.prefix(PipelineConstants.definitionsShown)
            return "\(part): \(shown.joined(separator: "; "))"
        }
        return told.joined(separator: ". ")
    }
}
