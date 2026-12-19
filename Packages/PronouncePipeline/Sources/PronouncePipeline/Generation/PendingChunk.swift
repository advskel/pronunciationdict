import Foundation

/// A chunk waiting for its answers in `data/work/gaps/` (D-323): its lines as the generator is
/// given them, its canaries beside them, and the answer parts written so far (D-314).
internal struct PendingChunk {
    /// The chunk's name.
    internal let name: ChunkName

    /// The repository's folder.
    internal let root: URL

    /// The folder of pending chunks.
    private var folder: URL { root.appendingPathComponent(PipelineConstants.gapsFolder) }

    /// The file of the chunk's lines.
    internal var linesFile: URL {
        folder.appendingPathComponent("\(name).\(PipelineConstants.chunkLinesExtension)")
    }

    /// The file of the chunk's canaries.
    internal var canariesFile: URL {
        folder.appendingPathComponent("\(name)\(PipelineConstants.canariesSuffix)")
    }

    /// The answer parts written so far, in order of their numbers.
    internal var parts: [URL] {
        let prefix = "\(name)\(PipelineConstants.partInfix)"
        let suffix = "." + PipelineConstants.recordsExtension
        let files = (try? FileManager.default.contentsOfDirectory(atPath: folder.path)) ?? []
        let numbered = files.compactMap { file -> (Int, String)? in
            guard file.hasPrefix(prefix), file.hasSuffix(suffix),
                let number = Int(file.dropFirst(prefix.count).dropLast(suffix.count))
            else {
                return nil
            }
            return (number, file)
        }
        return numbered.sorted { $0.0 < $1.0 }.map { folder.appendingPathComponent($0.1) }
    }

    /// The number the next answer part takes.
    internal var nextPartNumber: Int {
        let numbers = parts.compactMap { url in
            let stem = url.deletingPathExtension().lastPathComponent
            return Int(stem.components(separatedBy: PipelineConstants.partInfix).last ?? "")
        }
        return (numbers.max() ?? 0) + 1
    }

    /// The names of every chunk waiting in the folder, in list order, then by number.
    ///
    /// - Parameter root: The repository's folder.
    /// - Returns: The names.
    internal static func names(root: URL) -> [ChunkName] {
        let gaps = root.appendingPathComponent(PipelineConstants.gapsFolder)
        let files = (try? FileManager.default.contentsOfDirectory(atPath: gaps.path)) ?? []
        let suffix = "." + PipelineConstants.chunkLinesExtension
        let names = files.filter { $0.hasSuffix(suffix) }.compactMap { file in
            ChunkName(String(file.dropLast(suffix.count)))
        }
        let order = GapList.ordered
        return names.sorted { first, second in
            ((order.firstIndex(of: first.list) ?? 0), first.number)
                < ((order.firstIndex(of: second.list) ?? 0), second.number)
        }
    }

    /// Deletes one file.
    ///
    /// - Parameter url: The file.
    /// - Throws: `PipelineError.writeFailed`.
    private static func remove(_ url: URL) throws(PipelineError) {
        do {
            try FileManager.default.removeItem(at: url)
        } catch {
            throw .writeFailed(path: url.path, reason: error.localizedDescription)
        }
    }

    /// The non-blank lines of a text file.
    ///
    /// - Parameters:
    ///   - url: The file.
    ///   - root: The repository's folder, for the message.
    /// - Returns: The lines.
    /// - Throws: `PipelineError.missingInput` when the file cannot be read as UTF-8.
    private static func textLines(of url: URL, root: URL) throws(PipelineError) -> [String] {
        guard let data = FileManager.default.contents(atPath: url.path),
            let text = String(data: data, encoding: .utf8)
        else {
            let path = url.path.replacingOccurrences(of: root.path + "/", with: "")
            throw .missingInput(path)
        }
        return text.split(whereSeparator: \.isNewline).map(String.init).filter { line in
            !line.allSatisfy(\.isWhitespace)
        }
    }
    /// The file of one answer part (D-314).
    ///
    /// - Parameter number: The part's number, from 1.
    /// - Returns: Its address.
    internal func partFile(_ number: Int) -> URL {
        folder.appendingPathComponent(
            "\(name)\(PipelineConstants.partInfix)\(number).\(PipelineConstants.recordsExtension)")
    }

    /// Writes a new chunk's lines and canaries.
    ///
    /// - Parameters:
    ///   - lines: The lines, canaries among them.
    ///   - canaries: The canaries.
    /// - Throws: `PipelineError.writeFailed`.
    internal func write(lines: [GapLine], canaries: [Canary]) throws(PipelineError) {
        try SafeFile.write(Data(lines.map { $0.text + "\n" }.joined().utf8), to: linesFile)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        var text = ""
        for canary in canaries {
            guard let data = try? encoder.encode(canary) else {
                throw .writeFailed(path: canariesFile.path, reason: "cannot encode a canary")
            }
            text += (String(bytes: data, encoding: .utf8) ?? "") + "\n"
        }
        try SafeFile.write(Data(text.utf8), to: canariesFile)
    }

    /// The chunk's lines, canaries among them.
    ///
    /// - Returns: The lines.
    /// - Throws: `PipelineError.missingInput` when the chunk is not waiting.
    internal func lines() throws(PipelineError) -> [GapLine] {
        try Self.textLines(of: linesFile, root: root).map(GapLine.init(text:))
    }

    /// The chunk's canaries.
    ///
    /// - Returns: The canaries.
    /// - Throws: `PipelineError.missingInput` when the file is missing, or
    ///   `PipelineError.unreadableFile` for a line that is not a canary.
    internal func canaries() throws(PipelineError) -> [Canary] {
        var canaries: [Canary] = []
        for line in try Self.textLines(of: canariesFile, root: root) {
            guard let canary = try? JSONDecoder().decode(Canary.self, from: Data(line.utf8)) else {
                throw .unreadableFile(file: canariesFile.path, reason: "not a canary: \(line)")
            }
            canaries.append(canary)
        }
        return canaries
    }

    /// The answer lines of every part, joined in order (D-314).
    ///
    /// - Returns: The lines.
    /// - Throws: `PipelineError.missingInput` when a part cannot be read.
    internal func answers() throws(PipelineError) -> [String] {
        var answers: [String] = []
        for part in parts {
            answers += try Self.textLines(of: part, root: root)
        }
        return answers
    }

    /// The lines no part answers yet, in order, for the next subagent after a cut-off (D-314).
    ///
    /// - Returns: The lines.
    /// - Throws: `PipelineError` when a file cannot be read.
    internal func unanswered() throws(PipelineError) -> [GapLine] {
        let answered = Set(try answers().compactMap(ChunkCheck.match))
        return try lines().filter { !answered.contains($0.match) }
    }

    /// Deletes the answer parts, after a rejection (REQ-GEN-4).
    ///
    /// - Throws: `PipelineError.writeFailed`.
    internal func removeParts() throws(PipelineError) {
        for part in parts {
            try Self.remove(part)
        }
    }

    /// Deletes every file of the chunk, once it is accepted.
    ///
    /// - Throws: `PipelineError.writeFailed`.
    internal func removeAll() throws(PipelineError) {
        try removeParts()
        try Self.remove(linesFile)
        try Self.remove(canariesFile)
    }
}
