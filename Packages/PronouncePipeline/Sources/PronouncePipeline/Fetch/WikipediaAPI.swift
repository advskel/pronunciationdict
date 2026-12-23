import Foundation

/// Asks Wikipedia's API one request at a time, with `maxlag` and the tool's User-Agent, waiting
/// whenever the server asks to (REQ-SRC-4, D-155): what the crawl of the articles and the one of
/// the evidence (REQ-REV-8) share.
internal struct WikipediaAPI {
    /// The API's error code for replication lag (`maxlag`).
    private static let lagCode = "maxlag"

    /// What makes the requests.
    internal let transport: any Transport

    /// What waits when the server asks to.
    internal let pause: any Pause

    /// The folder where an answer waits to be read.
    internal let work: URL

    /// How often one request is made while the server refuses it and asks to wait.
    internal var attempts = PipelineConstants.wikipediaAttempts

    /// The seconds to wait before each request.
    internal var spacing = 0

    /// Where each wait the server asked for is reported.
    internal var report: @Sendable (String) -> Void = { _ in
        // Nothing is reported unless a crawl asks for it.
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
    /// - Returns: The parameters to pass back, by name.
    internal static func continuation(of answer: [String: Any]) -> [(String, String)] {
        guard let values = answer["continue"] as? [String: Any] else {
            return []
        }
        return values.compactMapValues { value in
            // JSONSerialization gives a number as one that bridges to Int, or else to Double.
            (value as? String) ?? (value as? Int).map(String.init)
                ?? (value as? Double).map { number in "\(number)" }
        }
        .sorted { $0.key < $1.key }
        .map { ($0.key, $0.value) }
    }

    /// Reads an answer as a JSON object.
    ///
    /// - Parameter data: The answer's bytes.
    /// - Returns: The object.
    /// - Throws: `PipelineError.downloadFailed` when it is not one.
    internal static func object(_ data: Data) throws(PipelineError) -> [String: Any] {
        guard let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw .downloadFailed(
                url: PipelineConstants.wikipediaAPI, reason: "the answer is not a JSON object")
        }
        return object
    }

    /// Makes one request, waiting and trying again while the server asks to wait.
    ///
    /// - Parameter items: The query's parameters besides those every request has.
    /// - Returns: The answer's bytes.
    /// - Throws: `PipelineError.serverBusy` when the server still asks to wait after the last
    ///   attempt, and `.downloadFailed` or `.writeFailed` as the transport does.
    internal func request(_ items: [(String, String)]) async throws(PipelineError) -> Data {
        let url = Self.url(items)
        let file = work.appendingPathComponent(".answer")
        if spacing > 0 {
            await pause.wait(seconds: spacing)
        }
        var lastBusy = PipelineError.serverBusy(url: url.absoluteString, retryAfter: nil)
        var refusals = 0
        var lags = 0
        while refusals < attempts, lags < PipelineConstants.wikipediaAttempts {
            do {
                try await transport.download(
                    from: url, userAgent: PipelineConstants.userAgent, to: file)
            } catch .serverBusy(let busyURL, let retryAfter) {
                lastBusy = .serverBusy(url: busyURL, retryAfter: retryAfter)
                refusals += 1
                report("the server asked to wait \(retryAfter.map(String.init) ?? "a while")")
                if refusals < attempts {
                    await pause.wait(seconds: Self.wait(retryAfter))
                }
                continue
            }
            let data = FileManager.default.contents(atPath: file.path) ?? Data()
            try? FileManager.default.removeItem(at: file)
            let answer = try Self.object(data)
            if let error = answer["error"] as? [String: Any] {
                guard error["code"] as? String == Self.lagCode else {
                    let info = error["info"] as? String ?? "an error"
                    throw .downloadFailed(url: url.absoluteString, reason: info)
                }
                // D-155: replication lag is answered with status 200; wait and try again.
                lags += 1
                report("the server's copies lag; waiting")
                await pause.wait(seconds: PipelineConstants.wikipediaPauseSeconds)
                continue
            }
            return data
        }
        throw lastBusy
    }

    /// Every answer to a query, following the API's continuation, each on one line.
    ///
    /// - Parameter items: The query's parameters besides those every request has.
    /// - Returns: The answers, a line break after each.
    /// - Throws: As `request(_:)` does.
    internal func lines(_ items: [(String, String)]) async throws(PipelineError) -> Data {
        let newline = UInt8(ascii: "\n")
        // JSON allows a space between tokens, and a line break inside a string is always escaped.
        let space = UInt8(ascii: " ")
        var lines = Data()
        var next: [(String, String)] = []
        repeat {
            let data = try await request(items + next)
            next = Self.continuation(of: try Self.object(data))
            lines.append(Data(data.map { $0 == newline ? space : $0 }))
            lines.append(newline)
        } while !next.isEmpty
        return lines
    }
}
