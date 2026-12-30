import Foundation

/// The batches sent and their results on the disk, `data/work/direct/batches/`, written before
/// anything else is done with them (REQ-GEN-16).
internal struct BatchLedger: Sendable {
    /// What the files held when a run began.
    internal struct Contents: Sendable {
        /// The batch whose making had no answer yet, if there is one.
        internal var sending: BatchRecord?

        /// The batches without results.
        internal var open: [BatchRecord] = []

        /// The IDs of every batch.
        internal var ids: Set<String> = []

        /// The good results that may be taken, and the refusals, which would come again, by their
        /// calls' names, with their batches' IDs.
        internal var replies: [String: (batchID: String, reply: DirectReply)] = [:]

        /// What every result cost, in dollars.
        internal var spent = 0.0
    }

    /// The folder.
    private let folder: URL

    /// The batches, a line each.
    private var batches: URL { folder.appendingPathComponent("batches.jsonl") }

    /// The batch that is being sent.
    private var sending: URL { folder.appendingPathComponent("sending.json") }

    /// The results not to be taken again, a batch's ID and a call's name a line.
    private var forgotten: URL { folder.appendingPathComponent("forgotten.txt") }

    /// Prepares the files of a repository.
    ///
    /// - Parameter root: The repository's folder.
    internal init(root: URL) {
        folder = root.appendingPathComponent(PipelineConstants.batchFolder)
    }

    /// A line of the forgotten results.
    ///
    /// - Parameters:
    ///   - batchID: The batch's ID.
    ///   - key: The call's name.
    /// - Returns: The line.
    private static func line(_ batchID: String, _ key: String) -> String { "\(batchID) \(key)" }

    /// A record as JSON.
    ///
    /// - Parameter record: The record.
    /// - Returns: Its line.
    /// - Throws: `PipelineError.writeFailed`.
    private func encoded(_ record: BatchRecord) throws(PipelineError) -> Data {
        guard let data = try? JSONEncoder().encode(record) else {
            throw .writeFailed(path: folder.path, reason: "cannot encode a batch's record")
        }
        return data
    }

    /// Adds a line to a file.
    ///
    /// - Parameters:
    ///   - line: The line.
    ///   - file: The file.
    /// - Throws: `PipelineError.writeFailed`.
    private func add(_ line: Data, to file: URL) throws(PipelineError) {
        let old = FileManager.default.contents(atPath: file.path) ?? Data()
        try SafeFile.write(old + line + Data("\n".utf8), to: file)
    }

    /// The file of a batch's results.
    ///
    /// - Parameter batchID: The batch's ID.
    /// - Returns: The file.
    private func results(of batchID: String) -> URL {
        folder.appendingPathComponent("\(batchID).results.jsonl")
    }

    /// Reads every file.
    ///
    /// - Returns: What they hold.
    /// - Throws: `PipelineError.unreadableFile` for a file that cannot be understood, so that no
    ///   run spends money on what it does not see.
    internal func read() throws(PipelineError) -> Contents {
        let files = FileManager.default
        var contents = Contents()
        do {
            contents.sending = try files.contents(atPath: sending.path)
                .map { try JSONDecoder().decode(BatchRecord.self, from: $0) }
            let left =
                files.contents(atPath: forgotten.path)
                .flatMap { String(bytes: $0, encoding: .utf8) } ?? ""
            let dropped = Set(left.split(whereSeparator: \.isNewline).map(String.init))
            for line in (files.contents(atPath: batches.path) ?? Data())
                .split(separator: UInt8(ascii: "\n"))
            {
                let record = try JSONDecoder().decode(BatchRecord.self, from: line)
                guard let batchID = record.batchID, contents.ids.insert(batchID).inserted else {
                    continue
                }
                guard let data = files.contents(atPath: results(of: batchID).path) else {
                    contents.open.append(record)
                    continue
                }
                for result in try BatchResult.list(data) {
                    contents.spent += result.cost
                    let reply = result.reply
                    if reply.isComplete || reply.isRefused,
                        !dropped.contains(Self.line(batchID, result.customId))
                    {
                        contents.replies[result.customId] = (batchID, reply)
                    }
                }
            }
        } catch {
            throw .unreadableFile(file: folder.path, reason: "\(error)")
        }
        return contents
    }

    /// Notes a batch before it is sent.
    ///
    /// - Parameter record: The batch, without an ID.
    /// - Throws: `PipelineError.writeFailed`.
    internal func begin(_ record: BatchRecord) throws(PipelineError) {
        try SafeFile.write(try encoded(record), to: sending)
    }

    /// Notes a batch that the server has.
    ///
    /// - Parameter record: The batch, with its ID.
    /// - Throws: `PipelineError.writeFailed`.
    internal func add(_ record: BatchRecord) throws(PipelineError) {
        try add(try encoded(record), to: batches)
        endSending()
    }

    /// Forgets the batch that was about to be sent, since the server does not have it.
    internal func endSending() {
        try? FileManager.default.removeItem(at: sending)
    }

    /// Keeps a batch's results.
    ///
    /// - Parameters:
    ///   - data: The server's file.
    ///   - batchID: The batch's ID.
    /// - Throws: `PipelineError.writeFailed`.
    internal func save(_ data: Data, of batchID: String) throws(PipelineError) {
        try SafeFile.write(data, to: results(of: batchID))
    }

    /// Notes that a result is not to be taken again.
    ///
    /// - Parameters:
    ///   - key: The call's name.
    ///   - batchID: The batch's ID.
    /// - Throws: `PipelineError.writeFailed`.
    internal func forget(_ key: String, of batchID: String) throws(PipelineError) {
        try add(Data(Self.line(batchID, key).utf8), to: forgotten)
    }
}
