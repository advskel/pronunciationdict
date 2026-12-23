import Foundation

/// The files of a crawl of Wikipedia: a work folder that holds each batch of answers as it
/// arrives, so that an interrupted crawl resumes there, and the dated snapshot they are joined
/// into (D-155, REQ-REV-8).
internal struct CrawlSnapshot {
    /// How many digits a batch's number has in its file name.
    private static let batchDigits = 5

    /// The extension of a batch's file.
    private static let batchExtension = ".jsonl"

    /// The repository's folder.
    internal let root: URL

    /// The source's code, which names its folder under `data/raw/` (REQ-IMP-3).
    internal let source: String

    /// The snapshot's file name.
    internal let name: String

    /// Where each step is reported.
    internal let report: @Sendable (String) -> Void

    /// The source's folder.
    private var folder: URL {
        root.appendingPathComponent(PipelineConstants.rawFolder).appendingPathComponent(source)
    }

    /// The work folder, kept until the snapshot is written.
    internal var work: URL {
        folder.appendingPathComponent(PipelineConstants.wikipediaWorkFolder)
    }

    /// The snapshot's file.
    private var target: URL { folder.appendingPathComponent(name) }

    /// Whether the snapshot is written already.
    internal var exists: Bool { FileManager.default.fileExists(atPath: target.path) }

    /// Refuses to go on when the snapshot exists already: a pinned snapshot is never replaced
    /// (D-155, R2-36).
    ///
    /// - Throws: `PipelineError.writeFailed` when the file exists.
    internal func refuseToReplace() throws(PipelineError) {
        if exists {
            throw .writeFailed(
                path: target.path,
                reason: "a snapshot of this date exists; a crawl never replaces one (D-155)")
        }
    }

    /// The lines of a list kept in the work folder, such as the titles to ask about.
    ///
    /// - Parameter name: The list's file name.
    /// - Returns: The lines; none when the list is not made yet.
    internal func list(_ name: String) -> [String] {
        let data = FileManager.default.contents(atPath: work.appendingPathComponent(name).path)
        let text = data.flatMap { String(data: $0, encoding: .utf8) } ?? ""
        return text.split(separator: "\n").map(String.init)
    }

    /// Keeps a list in the work folder.
    ///
    /// - Parameters:
    ///   - lines: The lines.
    ///   - name: The list's file name.
    /// - Throws: `PipelineError.writeFailed`.
    internal func save(_ lines: [String], as name: String) throws(PipelineError) {
        try SafeFile.write(
            Data(lines.map { $0 + "\n" }.joined().utf8), to: work.appendingPathComponent(name))
    }

    /// Asks about titles in batches, one at a time, saving each batch's answers as they arrive;
    /// a batch already saved is not asked again.
    ///
    /// - Parameters:
    ///   - titles: The titles.
    ///   - size: The most titles in a batch.
    ///   - prefix: The start of the batches' file names.
    ///   - ask: What asks about one batch and gives its answers, one a line.
    /// - Returns: The batches' files, in order.
    /// - Throws: `PipelineError` when a batch fails or cannot be saved.
    internal func batches(
        of titles: [String],
        size: Int,
        prefix: String,
        ask: ([String]) async throws(PipelineError) -> Data
    ) async throws(PipelineError) -> [URL] {
        let starts = Array(stride(from: 0, to: titles.count, by: size))
        var files: [URL] = []
        for (index, start) in starts.enumerated() {
            let number = String(index + 1)
            let zeros = String(repeating: "0", count: max(0, Self.batchDigits - number.count))
            let file = work.appendingPathComponent(prefix + zeros + number + Self.batchExtension)
            files.append(file)
            if FileManager.default.fileExists(atPath: file.path) {
                continue
            }
            let batch = Array(titles[start..<min(start + size, titles.count)])
            try SafeFile.write(try await ask(batch), to: file)
            report("batch \(index + 1) of \(starts.count)")
        }
        return files
    }

    /// Joins the batches into the snapshot, and removes the work folder.
    ///
    /// - Parameter files: The batches' files, in order.
    /// - Returns: The snapshot's path from the repository's folder, and its SHA-256.
    /// - Throws: `PipelineError.missingInput` when a batch is missing, and `.writeFailed` when
    ///   the snapshot exists already or cannot be written.
    internal func finish(joining files: [URL]) throws(PipelineError)
        -> (path: String, sha256: String)
    {
        var joined = Data()
        for file in files {
            guard let data = FileManager.default.contents(atPath: file.path) else {
                throw .missingInput(file.path)
            }
            joined.append(data)
        }
        try refuseToReplace()
        try SafeFile.write(try GzipWriter.gzip(joined), to: target)
        try? FileManager.default.removeItem(at: work)
        return (
            "\(PipelineConstants.rawFolder)/\(source)/\(name)", FileHash.sha256(of: target) ?? ""
        )
    }
}
