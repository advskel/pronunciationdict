import Foundation
import PronounceKit
import Synchronization

/// The saved answers of a direct list, in the short form, `data/direct/<list>/` (REQ-GEN-12).
internal struct DirectAnswers: Sendable {
    /// The name of the log among the answers.
    private static let logName = "log.jsonl"

    /// The ending of a file of answers.
    private static let answersExtension = "txt"

    /// The digits of a chunk's number in its file's name, so that the names sort.
    private static let digits = 5

    /// The list.
    internal let list: DirectList

    /// The folder.
    internal let folder: URL

    /// Prepares the answers of a list.
    ///
    /// - Parameters:
    ///   - list: The list.
    ///   - root: The repository's folder.
    internal init(list: DirectList, root: URL) {
        self.list = list
        folder = root.appendingPathComponent(PipelineConstants.directFolder)
            .appendingPathComponent(list.rawValue)
    }

    /// The line of a name that got no valid answer.
    ///
    /// - Parameter name: The name.
    /// - Returns: The line.
    private static func unanswered(_ name: String) -> String {
        "\(name)|\(ShortAnswer.unansweredMark)|||"
    }

    /// The files of answers, in order.
    ///
    /// - Returns: The files.
    internal func files() -> [URL] {
        let names = (try? FileManager.default.contentsOfDirectory(atPath: folder.path)) ?? []
        let answers = names.filter { $0.hasSuffix("." + Self.answersExtension) }
        return answers.sorted().map { folder.appendingPathComponent($0) }
    }

    /// The lines of a file.
    ///
    /// - Parameter file: The file.
    /// - Returns: The lines.
    /// - Throws: `PipelineError.missingInput`.
    internal func lines(of file: URL) throws(PipelineError) -> [String] {
        guard let data = FileManager.default.contents(atPath: file.path),
            let text = String(data: data, encoding: .utf8)
        else {
            throw .missingInput(file.path)
        }
        return text.split(whereSeparator: \.isNewline).map(String.init)
    }

    /// The names already asked, those without an answer included.
    ///
    /// - Returns: The names.
    /// - Throws: `PipelineError.missingInput`.
    internal func askedNames() throws(PipelineError) -> Set<ExactText> {
        var names: Set<ExactText> = []
        for file in files() {
            names.formUnion(try lines(of: file).map { ExactText(ShortAnswer.name(of: $0)) })
        }
        return names
    }

    /// The names that were asked and have no answer in any file, for a last asking (REQ-GEN-12).
    ///
    /// - Returns: The names; not one that a later file answers or calls no name.
    /// - Throws: `PipelineError.missingInput`.
    internal func unansweredNames() throws(PipelineError) -> Set<ExactText> {
        var open: Set<ExactText> = []
        for file in files() {
            for line in try lines(of: file) {
                let name = ShortAnswer.name(of: line)
                if line == Self.unanswered(name) {
                    open.insert(ExactText(name))
                } else if !open.isEmpty {
                    open.remove(ExactText(name))
                }
            }
        }
        return open
    }

    /// The names with an answer, in the files' order, without the checks of `records()`, which take
    /// minutes on millions of answers.
    ///
    /// - Returns: The names; not those without an answer or that are no names.
    /// - Throws: `PipelineError.missingInput`.
    internal func answeredNames() throws(PipelineError) -> [String] {
        var names: [String] = []
        for file in files() {
            names += try lines(of: file).filter(ShortAnswer.isAnswered)
                .map(ShortAnswer.name(of:))
        }
        return names
    }

    /// The number of the next chunk.
    ///
    /// - Returns: One more than the highest.
    /// - Throws: `PipelineError.unreadableFile` for a file whose name is no number.
    internal func nextNumber() throws(PipelineError) -> Int {
        guard let last = files().last else {
            return 1
        }
        guard let number = Int(last.deletingPathExtension().lastPathComponent) else {
            throw .unreadableFile(file: last.path, reason: "its name is no chunk's number")
        }
        return number + 1
    }

    /// Removes the last file when the log has no line for it: the program was ended between the
    /// two, so its names are asked again (REQ-GEN-12).
    ///
    /// Only the last file can lack its line for that reason. Any other means that the log itself
    /// lost lines, and then nothing is removed.
    ///
    /// - Returns: The removed chunk's name, or nil when every file has its line.
    /// - Throws: `PipelineError.unreadableFile` when an earlier file has no line.
    internal func removeUnlogged() throws(PipelineError) -> String? {
        let logged = Set(try logLines().map(\.chunk))
        let files = files()
        let unlogged = files.filter { !logged.contains(name(of: $0)) }
        guard let file = unlogged.first else {
            return nil
        }
        guard file == files.last else {
            throw .unreadableFile(
                file: file.path, reason: "the log has no line for it, though later files exist")
        }
        do {
            try FileManager.default.removeItem(at: file)
        } catch {
            throw .writeFailed(path: file.path, reason: error.localizedDescription)
        }
        return name(of: file)
    }

    /// The name in the log of a file's chunk.
    ///
    /// - Parameter file: The file.
    /// - Returns: Such as `missing-names/00001`.
    private func name(of file: URL) -> String {
        "\(list.rawValue)/\(file.deletingPathExtension().lastPathComponent)"
    }

    /// A chunk's name in the log.
    ///
    /// - Parameter number: Its number.
    /// - Returns: Such as `missing-names/00001`.
    internal func name(of number: Int) -> String {
        "\(list.rawValue)/\(fileStem(number))"
    }

    /// A chunk's file name without its ending.
    ///
    /// - Parameter number: Its number.
    /// - Returns: The number with leading zeros.
    private func fileStem(_ number: Int) -> String {
        let text = String(number)
        return String(repeating: "0", count: max(0, Self.digits - text.count)) + text
    }

    /// Saves a chunk: its answers, then the names that got none.
    ///
    /// - Parameters:
    ///   - chunk: The chunk.
    ///   - number: Its number.
    /// - Returns: The file's hash, for the log.
    /// - Throws: `PipelineError.writeFailed`.
    internal func save(_ chunk: DirectChunk, number: Int) throws(PipelineError) -> String {
        let lines = chunk.kept + chunk.unanswered.map { Self.unanswered($0.name) }
        let file = folder.appendingPathComponent(fileStem(number))
            .appendingPathExtension(Self.answersExtension)
        try SafeFile.write(Data(lines.map { $0 + "\n" }.joined().utf8), to: file)
        guard let hash = FileHash.sha256(of: file) else {
            throw .missingInput(file.path)
        }
        return hash
    }

    /// The log.
    ///
    /// - Returns: Its lines; none before the first chunk.
    /// - Throws: `PipelineError.unreadableFile` for a line that is no log line.
    internal func logLines() throws(PipelineError) -> [DirectLogLine] {
        let url = folder.appendingPathComponent(Self.logName)
        guard let data = FileManager.default.contents(atPath: url.path) else {
            return []
        }
        do {
            return try data.split(separator: UInt8(ascii: "\n"))
                .map { try JSONDecoder().decode(DirectLogLine.self, from: $0) }
        } catch {
            throw .unreadableFile(file: url.path, reason: "not a log line")
        }
    }

    /// The records of every name with a sound, none of them reviewed (REQ-GEN-7).
    ///
    /// Each file is read on its own, on every core: the checks take a tenth of a millisecond for a
    /// line, and there will be millions (D-494).
    ///
    /// - Returns: The records, in the order they were asked.
    /// - Throws: `PipelineError.unreadableFile` for a line that the checks refuse.
    internal func records() throws(PipelineError) -> [Record] {
        let files = files()
        let results = Mutex<[Result<[Record], PipelineError>]>(
            Array(repeating: .success([]), count: files.count))
        DispatchQueue.concurrentPerform(iterations: files.count) { index in
            let result = autoreleasepool {
                Result { () throws(PipelineError) in try records(of: files[index]) }
            }
            results.withLock { $0[index] = result }
        }
        var records: [Record] = []
        for result in results.withLock(\.self) {
            records += try result.get()
        }
        return records
    }

    /// The records of one file.
    ///
    /// - Parameter file: The file.
    /// - Returns: The records, in the file's order.
    /// - Throws: `PipelineError`, as `records()` does.
    internal func records(of file: URL) throws(PipelineError) -> [Record] {
        var records: [Record] = []
        for line in try lines(of: file) {
            let name = ShortAnswer.name(of: line)
            switch ShortAnswer.read(line, for: name) {
            case .noName:
                continue

            case .record(let record):
                records.append(ChunkCheck.unreviewed(record, detail: ""))

            case .refused:
                guard line == Self.unanswered(name) else {
                    throw .unreadableFile(file: file.path, reason: "a refused line: \(line)")
                }
            }
        }
        return records
    }

    /// Adds a line to the log.
    ///
    /// - Parameter line: The line.
    /// - Throws: `PipelineError.writeFailed`.
    internal func log(_ line: DirectLogLine) throws(PipelineError) {
        let url = folder.appendingPathComponent(Self.logName)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        guard let encoded = try? encoder.encode(line) else {
            throw .writeFailed(path: url.path, reason: "cannot encode the log line")
        }
        let old = FileManager.default.contents(atPath: url.path) ?? Data()
        try SafeFile.write(old + encoded + Data("\n".utf8), to: url)
    }
}
