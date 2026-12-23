import Foundation

/// The version a pass's instructions give in their first lines, which its log records (REQ-CAT-6,
/// REQ-REV-3).
internal enum InstructionsVersion {
    /// The word before the version's number.
    private static let versionWord = "Version"

    /// The version of the instructions of a folder.
    ///
    /// - Parameters:
    ///   - file: The file's name.
    ///   - folder: The folder, from the repository's.
    ///   - root: The repository's folder.
    /// - Returns: The number after "Version".
    /// - Throws: `PipelineError.missingInput` or `PipelineError.unreadableFile`.
    internal static func read(
        file: String, folder: String, root: URL
    ) throws(PipelineError) -> Int {
        let path = "\(folder)/\(file)"
        guard
            let data = FileManager.default.contents(atPath: root.appendingPathComponent(path).path),
            let text = String(data: data, encoding: .utf8)
        else {
            throw .missingInput(path)
        }
        let words = text.split { $0.isWhitespace || $0 == "," }
        guard let index = words.firstIndex(of: Substring(versionWord)),
            words.indices.contains(index + 1), let version = Int(words[index + 1])
        else {
            throw .unreadableFile(file: path, reason: "no \"Version <number>\"")
        }
        return version
    }
}
