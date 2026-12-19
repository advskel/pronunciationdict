import Foundation
import PronounceKit

/// What the pipeline reads from the generator's instructions, `data/generated/INSTRUCTIONS.md`:
/// their version, for the log (REQ-GEN-5), and the spellings of their examples, which are never
/// canaries (REQ-GEN-2, D-319).
internal struct GeneratorInstructions: Equatable {
    /// The word before the version's number on the instructions' first lines.
    private static let versionWord = "Version"

    /// The fence that opens a block of example records.
    private static let recordsFence = "```json"

    /// The fence that closes a block.
    private static let fence = "```"

    /// The instructions' version.
    internal let version: Int

    /// The search key of every spelling of their example records.
    internal let exampleKeys: Set<String>

    /// Reads the instructions' text.
    ///
    /// - Parameters:
    ///   - text: The text.
    ///   - file: The file's path, for errors.
    /// - Throws: `PipelineError.unreadableFile` when it names no version.
    internal init(text: String, file: String) throws(PipelineError) {
        let words = text.split { $0.isWhitespace || $0 == "," }
        guard let index = words.firstIndex(of: Substring(Self.versionWord)),
            words.indices.contains(index + 1), let number = Int(words[index + 1])
        else {
            throw .unreadableFile(file: file, reason: "no \"Version <number>\"")
        }
        version = number
        var keys: Set<String> = []
        for block in text.components(separatedBy: Self.recordsFence).dropFirst() {
            let body = block.components(separatedBy: Self.fence).first ?? ""
            for line in body.split(separator: "\n") {
                if let record = try? RecordReader.read(String(line)) {
                    keys.insert(SpellingKeys.searchKey(record.spelling))
                }
            }
        }
        exampleKeys = keys
    }
    /// Reads the instructions.
    ///
    /// - Parameter root: The repository's folder.
    /// - Returns: What they say.
    /// - Throws: `PipelineError.missingInput` when the file is missing, or
    ///   `PipelineError.unreadableFile` when it names no version.
    internal static func read(root: URL) throws(PipelineError) -> Self {
        let path = "\(PipelineConstants.generatedFolder)/\(PipelineConstants.generatorInstructions)"
        guard
            let data = FileManager.default.contents(atPath: root.appendingPathComponent(path).path),
            let text = String(data: data, encoding: .utf8)
        else {
            throw .missingInput(path)
        }
        return try Self(text: text, file: path)
    }
}
