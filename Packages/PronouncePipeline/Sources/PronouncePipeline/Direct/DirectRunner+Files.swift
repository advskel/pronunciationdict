import Foundation
import PronounceStore

/// Preparing a run from the repository's files (REQ-GEN-12).
extension DirectRunner {
    /// Prepares the run of a list from its files in `data/direct/`.
    ///
    /// - Parameters:
    ///   - list: The list.
    ///   - root: The repository's folder.
    ///   - call: What makes a call, with the list's instructions.
    ///   - date: The date, for the log.
    ///   - share: The used share of the week's limit at which the run stops, or nil when API
    ///     credits pay.
    ///   - callsAtOnce: The calls at once.
    ///   - stop: What may stop the run from outside.
    ///   - report: Says what happened.
    /// - Throws: `PipelineError` when a file is missing or has no version.
    internal init(
        list: DirectList,
        root: URL,
        call: @escaping Call,
        date: String,
        share: Double?,
        callsAtOnce: Int,
        stop: DirectStop,
        report: @escaping @Sendable (String) -> Void
    ) throws(PipelineError) {
        let folder = PipelineConstants.directFolder
        let instructions = try Self.text("\(folder)/\(list.instructionsFile)", root: root)
        self.list = list
        answers = DirectAnswers(list: list, root: root)
        hidden = HiddenName.list(try Self.text("\(folder)/\(list.hiddenFile)", root: root))
        instructionsVersion = try InstructionsVersion.read(
            file: list.instructionsFile, folder: folder, root: root)
        self.date = date
        self.share = share
        self.callsAtOnce = callsAtOnce
        ask = { lines throws(PipelineError) in
            try await call(lines, instructions)
        }
        pause = { seconds in
            await stop.pause(seconds) { try? await Task.sleep(for: $0) }
        }
        self.stop = stop
        self.report = report
    }

    /// The search keys of the last build.
    ///
    /// - Parameter root: The repository's folder.
    /// - Returns: The keys, those of the names only the AI gives included, with their popularity.
    /// - Throws: `PipelineError.unreadableFile` when there is no readable dictionary.
    internal static func searchKeys(root: URL) async throws(PipelineError) -> [SearchKeyRow] {
        let path = PipelineConstants.dictionaryPath
        do {
            return try await DictionaryReader(url: root.appendingPathComponent(path)).searchKeys()
        } catch {
            throw .unreadableFile(file: path, reason: "\(error)")
        }
    }

    /// Reads a text file of the repository.
    ///
    /// - Parameters:
    ///   - path: Its path from the root.
    ///   - root: The repository's folder.
    /// - Returns: The text.
    /// - Throws: `PipelineError.missingInput`.
    internal static func text(_ path: String, root: URL) throws(PipelineError) -> String {
        guard
            let data = FileManager.default.contents(atPath: root.appendingPathComponent(path).path),
            let text = String(data: data, encoding: .utf8)
        else {
            throw .missingInput(path)
        }
        return text
    }
}
