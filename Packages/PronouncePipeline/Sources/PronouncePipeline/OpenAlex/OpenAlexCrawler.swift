import Foundation

/// Counts the names of OpenAlex's authors into one table (D-496, REQ-SRC-5).
///
/// The files, 74 GB, are read one by one and deleted; what stays of each is its count of names, so
/// a run that is cut off goes on where it stopped.
internal struct OpenAlexCrawler {
    /// The folder of the counts of each file, until they are joined.
    private static let workFolder = "openalex"

    /// Does the network's work.
    internal let transport: any Transport

    /// The repository's folder.
    internal let root: URL

    /// How many files are read at once.
    internal let filesAtOnce: Int

    /// Says how far the run is.
    internal let report: @Sendable (String) -> Void

    /// The folder of the counts.
    private var work: URL {
        root.appendingPathComponent(PipelineConstants.workFolder)
            .appendingPathComponent(Self.workFolder)
    }

    /// Reads the text of a file.
    ///
    /// - Parameter url: The file.
    /// - Returns: The text.
    /// - Throws: `PipelineError.missingInput`.
    private static func text(of url: URL) throws(PipelineError) -> String {
        guard let data = FileManager.default.contents(atPath: url.path),
            let text = String(data: data, encoding: .utf8)
        else {
            throw .missingInput(url.path)
        }
        return text
    }

    /// Reads every file and writes the table.
    ///
    /// - Returns: The table's path in the repository and its hash.
    /// - Throws: `PipelineError` when a download fails or a file cannot be read or written.
    internal func crawl() async throws(PipelineError) -> (path: String, sha256: String) {
        let list = work.appendingPathComponent("manifest.json")
        try await download(PipelineConstants.openAlexManifest, to: list)
        let manifest: OpenAlexManifest
        do {
            manifest = try JSONDecoder().decode(
                OpenAlexManifest.self, from: Data(try Self.text(of: list).utf8))
        } catch {
            throw .unreadableFile(file: list.path, reason: "\(error)")
        }
        let counts = manifest.files.indices.map { place in
            work.appendingPathComponent("\(manifest.date)-\(place).tsv")
        }
        let open = manifest.files.indices.filter { place in
            !FileManager.default.fileExists(atPath: counts[place].path)
        }
        report("\(open.count) of \(counts.count) files to read")
        try await count(open.map { (manifest.files[$0].webAddress, counts[$0]) })
        var tally = NameTally()
        for file in counts {
            for row in try Self.text(of: file).split(separator: "\n") {
                try tally.add(row: row, file: file.path)
            }
        }
        let path =
            "\(PipelineConstants.rawFolder)/\(PipelineConstants.openAlex.rawValue)/"
            + "names-\(manifest.date).tsv.gz"
        let table = root.appendingPathComponent(path)
        let bytes = Data(tally.rows.map { $0 + "\n" }.joined().utf8)
        try SafeFile.write(try GzipWriter.gzip(bytes), to: table)
        return (path, FileHash.sha256(of: table) ?? "")
    }

    /// Downloads a file.
    ///
    /// - Parameters:
    ///   - address: Its address.
    ///   - file: Where it goes.
    /// - Throws: `PipelineError` when it cannot be downloaded.
    private func download(_ address: String, to file: URL) async throws(PipelineError) {
        guard let url = URL(string: address) else {
            throw .downloadFailed(url: address, reason: "not an address")
        }
        do {
            try FileManager.default.createDirectory(
                at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        } catch {
            throw .writeFailed(path: file.path, reason: error.localizedDescription)
        }
        try await transport.download(
            from: url, userAgent: PipelineConstants.userAgent, to: file)
    }

    /// Counts the names of some files, several at once.
    ///
    /// - Parameter files: Each file's address and where its counts go.
    /// - Throws: `PipelineError` of the first that fails; the others under way end first.
    private func count(_ files: [(address: String, counts: URL)]) async throws(PipelineError) {
        var waiting = files[...]
        let result = await withTaskGroup(
            of: Result<Void, PipelineError>.self, returning: Result<Void, PipelineError>.self
        ) { group in
            var failure: PipelineError?
            var (running, done) = (0, 0)
            while true {
                while failure == nil, running < filesAtOnce, let next = waiting.popFirst() {
                    running += 1
                    group.addTask {
                        do throws(PipelineError) {
                            return .success(try await count(next.address, into: next.counts))
                        } catch {
                            return .failure(error)
                        }
                    }
                }
                guard let ended = await group.next() else {
                    return failure.map(Result.failure) ?? .success(())
                }
                running -= 1
                done += 1
                report("\(done) of \(files.count) files read")
                if case .failure(let error) = ended {
                    failure = failure ?? error
                }
            }
        }
        try result.get()
    }

    /// Counts the names of one file.
    ///
    /// - Parameters:
    ///   - address: Its address.
    ///   - counts: Where its counts go.
    /// - Throws: `PipelineError` when it cannot be downloaded, read, or written.
    private func count(_ address: String, into counts: URL) async throws(PipelineError) {
        let packed = counts.appendingPathExtension("gz")
        try await download(address, to: packed)
        defer {
            try? FileManager.default.removeItem(at: packed)
        }
        var tally = NameTally()
        try GzipLineStream(url: packed, path: address).forEachLine { line in
            if let author = OpenAlexAuthor(line: line) {
                tally.add(person: author.name, countries: author.countries, articles: 0)
            }
        }
        try SafeFile.write(Data(tally.rows.map { $0 + "\n" }.joined().utf8), to: counts)
    }
}
