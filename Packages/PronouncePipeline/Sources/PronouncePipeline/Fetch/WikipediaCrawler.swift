import Foundation

/// Crawls Wikipedia's API for the lead section of every article that uses `{{IPAc-en}}`, and
/// keeps the raw responses as one dated, compressed snapshot (D-24, D-155, REQ-SRC-1, -2, -4).
///
/// It lists the articles 500 a request, then asks for their leads 50 titles a request, one
/// request at a time, with `maxlag` and the tool's User-Agent. Each batch of leads is saved in a
/// work folder as it arrives, so an interrupted crawl resumes there; when every batch is in, the
/// responses are joined, one a line, into the snapshot, and the work folder is removed.
internal struct WikipediaCrawler {
    /// The API's error code for replication lag (`maxlag`).
    private static let lagCode = "maxlag"

    /// The name of the list of titles in the work folder.
    private static let titlesFile = "titles.txt"

    /// The start of each batch's file name in the work folder.
    private static let batchPrefix = "leads-"

    /// How many digits a batch's number has in its file name.
    private static let batchDigits = 5

    /// The extension of a batch's file.
    private static let batchExtension = ".jsonl"

    /// The byte that ends a line.
    private static let newline = UInt8(ascii: "\n")

    /// The byte a stray line break in a response becomes: JSON allows a space between tokens,
    /// and a line break inside a string is always escaped.
    private static let space = UInt8(ascii: " ")

    /// What makes the requests.
    internal let transport: any Transport

    /// What waits when the server asks to.
    internal let pause: any Pause

    /// The repository's folder.
    internal let root: URL

    /// The snapshot's date, YYYY-MM-DD: the day the crawl is made.
    internal let date: String

    /// Where each step is reported.
    internal let report: @Sendable (String) -> Void

    /// Wikipedia's folder under `data/raw/` (REQ-IMP-3).
    private var folder: URL {
        root.appendingPathComponent(PipelineConstants.rawFolder)
            .appendingPathComponent(PipelineConstants.wikipedia.rawValue)
    }

    /// The work folder, kept until the snapshot is written.
    private var work: URL {
        folder.appendingPathComponent(PipelineConstants.wikipediaWorkFolder)
    }

    /// The snapshot's file name.
    internal var snapshotName: String {
        PipelineConstants.wikipediaSnapshotPrefix + date
            + PipelineConstants.wikipediaSnapshotExtension
    }

    /// The address of a request: the API with the parameters every request has, then these.
    ///
    /// - Parameter items: The query's own parameters.
    /// - Returns: The address.
    internal static func url(_ items: [(String, String)]) -> URL {
        var components = URLComponents(string: PipelineConstants.wikipediaAPI)
        let common = [
            ("action", "query"), ("format", "json"), ("formatversion", "2"),
            ("maxlag", String(PipelineConstants.wikipediaMaxLag)),
        ]
        components?.queryItems = (common + items).map { URLQueryItem(name: $0.0, value: $0.1) }
        // A plus sign in a title would read as a space if left as it is.
        let query = components?.percentEncodedQuery?.replacing("+", with: "%2B")
        components?.percentEncodedQuery = query
        return components?.url ?? URL(fileURLWithPath: "/")
    }

    /// How long to wait for a server that asked: what it asked for, and at least the pause of
    /// D-155.
    ///
    /// - Parameter retryAfter: The seconds the server asked for, if it said.
    /// - Returns: The seconds to wait.
    private static func wait(_ retryAfter: Int?) -> Int {
        max(retryAfter ?? 0, PipelineConstants.wikipediaPauseSeconds)
    }

    /// The parameters that continue a query, every value of its `continue` object, or none when
    /// it is complete.
    ///
    /// - Parameter answer: The answer.
    /// - Returns: The parameters to pass back.
    private static func continuation(of answer: [String: Any]) -> [String: String] {
        guard let values = answer["continue"] as? [String: Any] else {
            return [:]
        }
        return values.compactMapValues { value in
            // JSONSerialization gives a number as one that bridges to Int, or else to Double.
            (value as? String) ?? (value as? Int).map(String.init)
                ?? (value as? Double).map { number in "\(number)" }
        }
    }

    /// Crawls, or resumes a crawl, and writes the snapshot.
    ///
    /// - Returns: The snapshot's path from the repository's folder, and its SHA-256.
    /// - Throws: `PipelineError` when a request fails, the server keeps asking to wait, an
    ///   answer is not the API's, or a file cannot be written; `.writeFailed` when a snapshot of
    ///   the same date exists, which a crawl never replaces (R2-36).
    internal func crawl() async throws(PipelineError) -> (path: String, sha256: String) {
        let target = folder.appendingPathComponent(snapshotName)
        try refuseToReplace(target)
        let titles = try await self.titles()
        let batches = stride(from: 0, to: titles.count, by: PipelineConstants.wikipediaLeadBatch)
            .map { start in
                Array(
                    titles[start..<min(start + PipelineConstants.wikipediaLeadBatch, titles.count)])
            }
        for (index, batch) in batches.enumerated() {
            let file = batchFile(index)
            if FileManager.default.fileExists(atPath: file.path) {
                continue
            }
            var lines = Data()
            for response in try await leads(of: batch) {
                lines.append(response)
                lines.append(Self.newline)
            }
            try SafeFile.write(lines, to: file)
            report("batch \(index + 1) of \(batches.count)")
        }
        var joined = Data()
        for index in batches.indices {
            guard let data = FileManager.default.contents(atPath: batchFile(index).path) else {
                throw .missingInput(batchFile(index).path)
            }
            joined.append(data)
        }
        try refuseToReplace(target)
        try SafeFile.write(try GzipWriter.gzip(joined), to: target)
        try? FileManager.default.removeItem(at: work)
        let path =
            "\(PipelineConstants.rawFolder)/\(PipelineConstants.wikipedia.rawValue)/"
            + snapshotName
        return (path, FileHash.sha256(of: target) ?? "")
    }

    /// Refuses to go on when the snapshot exists already: a pinned snapshot is never replaced
    /// (D-155, R2-36).
    ///
    /// - Parameter target: The snapshot's file.
    /// - Throws: `PipelineError.writeFailed` when the file exists.
    private func refuseToReplace(_ target: URL) throws(PipelineError) {
        if FileManager.default.fileExists(atPath: target.path) {
            throw .writeFailed(
                path: target.path,
                reason: "a snapshot of this date exists; a crawl never replaces one (D-155)")
        }
    }

    /// The titles of the articles that use the template, listed once and kept in the work
    /// folder.
    ///
    /// - Returns: The titles, in the API's order.
    /// - Throws: `PipelineError` when a request fails or an answer is not the API's.
    private func titles() async throws(PipelineError) -> [String] {
        let file = work.appendingPathComponent(Self.titlesFile)
        if let data = FileManager.default.contents(atPath: file.path),
            let text = String(data: data, encoding: .utf8)
        {
            return text.split(separator: "\n").map(String.init)
        }
        var titles: [String] = []
        var next: [String: String] = [:]
        repeat {
            var items = [
                ("list", "embeddedin"), ("eititle", PipelineConstants.wikipediaTemplate),
                ("einamespace", "0"), ("eilimit", String(PipelineConstants.wikipediaListBatch)),
            ]
            items += next.sorted { $0.key < $1.key }.map { ($0.key, $0.value) }
            let answer = try object(try await request(items))
            let listed = (answer["query"] as? [String: Any])?["embeddedin"] as? [[String: Any]]
            titles += (listed ?? []).compactMap { $0["title"] as? String }
            next = Self.continuation(of: answer)
            report("listed \(titles.count) articles")
        } while !next.isEmpty
        try SafeFile.write(Data(titles.map { $0 + "\n" }.joined().utf8), to: file)
        return titles
    }

    /// The responses for one batch of titles, following the API's continuation.
    ///
    /// - Parameter batch: Up to 50 titles.
    /// - Returns: Each response's bytes, on one line.
    /// - Throws: `PipelineError` when a request fails or an answer is not the API's.
    private func leads(of batch: [String]) async throws(PipelineError) -> [Data] {
        var responses: [Data] = []
        var next: [String: String] = [:]
        repeat {
            var items = [
                ("prop", "revisions|pageprops"), ("rvprop", "ids|timestamp|content"),
                ("rvslots", "main"), ("rvsection", "0"),
                ("ppprop", "disambiguation|wikibase-shortdesc"),
                ("titles", batch.joined(separator: "|")),
            ]
            items += next.sorted { $0.key < $1.key }.map { ($0.key, $0.value) }
            let data = try await request(items)
            next = Self.continuation(of: try object(data))
            responses.append(Data(data.map { $0 == Self.newline ? Self.space : $0 }))
        } while !next.isEmpty
        return responses
    }

    /// Makes one request, waiting and trying again while the server asks to wait.
    ///
    /// - Parameter items: The query's parameters besides those every request has.
    /// - Returns: The answer's bytes.
    /// - Throws: `PipelineError.serverBusy` when the server still asks to wait after the last
    ///   attempt, and `.downloadFailed` or `.writeFailed` as the transport does.
    private func request(_ items: [(String, String)]) async throws(PipelineError) -> Data {
        let url = Self.url(items)
        let file = work.appendingPathComponent(".answer")
        var lastBusy = PipelineError.serverBusy(url: url.absoluteString, retryAfter: nil)
        for _ in 0..<PipelineConstants.wikipediaAttempts {
            do {
                try await transport.download(
                    from: url, userAgent: PipelineConstants.userAgent, to: file)
            } catch .serverBusy(let busyURL, let retryAfter) {
                lastBusy = .serverBusy(url: busyURL, retryAfter: retryAfter)
                await pause.wait(seconds: Self.wait(retryAfter))
                continue
            }
            let data = FileManager.default.contents(atPath: file.path) ?? Data()
            try? FileManager.default.removeItem(at: file)
            let answer = try object(data)
            if let error = answer["error"] as? [String: Any] {
                guard error["code"] as? String == Self.lagCode else {
                    let info = error["info"] as? String ?? "an error"
                    throw .downloadFailed(url: url.absoluteString, reason: info)
                }
                // D-155: replication lag is answered with status 200; wait and try again.
                await pause.wait(seconds: PipelineConstants.wikipediaPauseSeconds)
                continue
            }
            return data
        }
        throw lastBusy
    }

    /// Reads an answer as a JSON object.
    ///
    /// - Parameter data: The answer's bytes.
    /// - Returns: The object.
    /// - Throws: `PipelineError.downloadFailed` when it is not one.
    private func object(_ data: Data) throws(PipelineError) -> [String: Any] {
        guard let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw .downloadFailed(
                url: PipelineConstants.wikipediaAPI, reason: "the answer is not a JSON object")
        }
        return object
    }

    /// The work file of one batch.
    ///
    /// - Parameter index: The batch's place, from 0.
    /// - Returns: The file.
    private func batchFile(_ index: Int) -> URL {
        let number = String(index + 1)
        let padded = String(repeating: "0", count: max(0, Self.batchDigits - number.count)) + number
        return work.appendingPathComponent(Self.batchPrefix + padded + Self.batchExtension)
    }
}
