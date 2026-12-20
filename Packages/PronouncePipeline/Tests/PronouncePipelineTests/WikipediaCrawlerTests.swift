import Foundation
import Testing

@testable import PronouncePipeline

/// Tests of the Wikipedia crawl against a scripted transport (D-155, REQ-SRC-4).
internal struct WikipediaCrawlerTests {
    /// A list answer with titles, continuing when a continuation is given.
    ///
    /// - Parameters:
    ///   - titles: The titles listed.
    ///   - next: The `eicontinue` value, if the list goes on.
    /// - Returns: The answer.
    private static func list(_ titles: [String], next: String? = nil) -> ScriptedTransport.Answer {
        let items = titles.map { #"{"ns": 0, "title": "\#($0)"}"# }.joined(separator: ",")
        let continuation =
            next.map { #""continue": {"eicontinue": "\#($0)", "continue": "-||"}, "# } ?? ""
        return .body(#"{\#(continuation)"query": {"embeddedin": [\#(items)]}}"#)
    }

    /// A lead answer for some titles.
    ///
    /// - Parameters:
    ///   - titles: The pages' titles.
    ///   - next: The `rvcontinue` value, if the batch goes on.
    /// - Returns: The answer.
    private static func leads(_ titles: [String], next: String? = nil)
        -> ScriptedTransport.Answer
    {
        let pages = titles.map { title in
            #"{"title": "\#(title)", "revisions": [{"revid": 1, "timestamp": "t", "#
                + #""slots": {"main": {"content": "'''\#(title)'''\n"}}}]}"#
        }
        let continuation = next.map { #""continue": {"rvcontinue": "\#($0)"}, "# } ?? ""
        return .body(
            #"{"batchcomplete": true, \#(continuation)"query": {"pages": ["#
                + pages.joined(separator: ",") + "]}}")
    }

    /// The query items of an address, by name.
    ///
    /// - Parameter url: The address.
    /// - Returns: Each item's value.
    private static func items(_ url: URL) -> [String: String] {
        let components = URLComponents(url: url, resolvingAgainstBaseURL: false)
        return Dictionary(
            (components?.queryItems ?? []).map { ($0.name, $0.value ?? "") }
        ) { first, _ in first }
    }

    /// The snapshot's lines.
    ///
    /// - Parameters:
    ///   - root: The repository.
    ///   - path: The snapshot's path.
    /// - Returns: Its lines.
    /// - Throws: `PipelineError` when it cannot be read.
    private static func lines(_ root: TemporaryRoot, _ path: String) throws -> [String] {
        var lines: [String] = []
        let stream = GzipLineStream(url: root.url.appendingPathComponent(path), path: path)
        try stream.forEachLine { line in
            lines.append(String(bytes: line, encoding: .utf8) ?? "")
        }
        return lines
    }

    /// A crawler for a repository.
    ///
    /// - Parameters:
    ///   - root: The repository.
    ///   - transport: The transport.
    ///   - pause: The pause.
    /// - Returns: The crawler.
    private static func crawler(
        _ root: TemporaryRoot, _ transport: ScriptedTransport, _ pause: RecordedPause
    ) -> WikipediaCrawler {
        WikipediaCrawler(
            transport: transport, pause: pause, root: root.url, date: "2026-12-16"
        ) { _ in
            // The steps reported are not checked here.
        }
    }

    @Test
    internal func `D-155 the crawl lists, asks for leads, and joins one snapshot`() async throws {
        let root = try TemporaryRoot()
        let transport = ScriptedTransport([
            Self.list(["Peabody, Massachusetts", "Ed Koch"], next: "10|20"),
            Self.list(["Worcester, Massachusetts"]),
            Self.leads(["Peabody, Massachusetts", "Ed Koch", "Worcester, Massachusetts"]),
        ])
        let pause = RecordedPause()
        let snapshot = try await Self.crawler(root, transport, pause).crawl()
        #expect(snapshot.path == "data/raw/wikipedia/wikipedia-2026-12-16.jsonl.gz")
        let file = root.url.appendingPathComponent(snapshot.path)
        #expect(snapshot.sha256 == FileHash.sha256(of: file))
        let lines = try Self.lines(root, snapshot.path)
        #expect(lines.count == 1)
        #expect(lines[0].contains(#"'''Ed Koch'''\n"#))
        let asked = transport.asked.map(Self.items)
        #expect(asked[0]["list"] == "embeddedin")
        #expect(asked[0]["eititle"] == "Template:IPAc-en")
        #expect(asked[0]["eilimit"] == "500")
        #expect(asked[1]["eicontinue"] == "10|20")
        #expect(asked[1]["continue"] == "-||")
        #expect(asked[2]["titles"] == "Peabody, Massachusetts|Ed Koch|Worcester, Massachusetts")
        #expect(asked[2]["rvsection"] == "0")
        #expect(asked[2]["ppprop"] == "disambiguation|wikibase-shortdesc")
        #expect(asked.allSatisfy { $0["maxlag"] == "5" && $0["formatversion"] == "2" })
        #expect(pause.asked.isEmpty)
        #expect(!FileManager.default.fileExists(atPath: root.url.path + "/data/raw/wikipedia/work"))
    }

    @Test
    internal func `REQ-SRC-4 leads go 50 titles a request`() async throws {
        let root = try TemporaryRoot()
        let titles = (1...51).map { "Title \($0)" }
        let transport = ScriptedTransport([
            Self.list(titles), Self.leads(Array(titles.prefix(50))), Self.leads(["Title 51"]),
        ])
        let snapshot = try await Self.crawler(root, transport, RecordedPause()).crawl()
        #expect(try Self.lines(root, snapshot.path).count == 2)
        let asked = transport.asked.map(Self.items)
        #expect(asked[1]["titles"]?.split(separator: "|").count == 50)
        #expect(asked[2]["titles"] == "Title 51")
    }

    @Test
    internal func `D-155 a batch that continues is asked again with every continue value`()
        async throws
    {
        let root = try TemporaryRoot()
        let transport = ScriptedTransport([
            Self.list(["A", "B"]), Self.leads(["A"], next: "7|8"), Self.leads(["B"]),
        ])
        let snapshot = try await Self.crawler(root, transport, RecordedPause()).crawl()
        #expect(try Self.lines(root, snapshot.path).count == 2)
        #expect(Self.items(transport.asked[2])["rvcontinue"] == "7|8")
    }

    @Test
    internal func `REQ-SRC-4 lag and rate limits are waited out, at least 5 seconds`() async throws
    {
        let root = try TemporaryRoot()
        let lag = ScriptedTransport.Answer.body(
            #"{"error": {"code": "maxlag", "info": "Waiting for db: 7 seconds lagged"}}"#)
        let transport = ScriptedTransport([
            lag, .failure(.serverBusy(url: "u", retryAfter: 12)),
            .failure(.serverBusy(url: "u", retryAfter: nil)), Self.list(["A"]), Self.leads(["A"]),
        ])
        let pause = RecordedPause()
        _ = try await Self.crawler(root, transport, pause).crawl()
        #expect(pause.asked == [5, 12, 5])
        #expect(transport.asked.count == 5)
    }

    @Test
    internal func `D-155 a server that keeps asking to wait stops the crawl`() async throws {
        let root = try TemporaryRoot()
        let busy = ScriptedTransport.Answer.failure(.serverBusy(url: "u", retryAfter: 1))
        let transport = ScriptedTransport(Array(repeating: busy, count: 40))
        await #expect(throws: PipelineError.serverBusy(url: "u", retryAfter: 1)) {
            _ = try await Self.crawler(root, transport, RecordedPause()).crawl()
        }
        #expect(transport.asked.count == PipelineConstants.wikipediaAttempts)
    }

    @Test
    internal func `D-155 an error answer from the API stops the crawl`() async throws {
        let root = try TemporaryRoot()
        let transport = ScriptedTransport([
            .body(#"{"error": {"code": "badvalue", "info": "Unrecognized value"}}"#)
        ])
        await #expect(throws: PipelineError.self) {
            _ = try await Self.crawler(root, transport, RecordedPause()).crawl()
        }
        let notJSON = ScriptedTransport([.body("<html>")])
        await #expect(throws: PipelineError.self) {
            _ = try await Self.crawler(root, notJSON, RecordedPause()).crawl()
        }
    }

    @Test
    internal func `D-155 an interrupted crawl resumes from its work folder`() async throws {
        let root = try TemporaryRoot()
        try root.write(Data("A\nB\n".utf8), to: "data/raw/wikipedia/work/titles.txt")
        try root.write(
            Data("{\"saved\": 1}\n".utf8), to: "data/raw/wikipedia/work/leads-00001.jsonl")
        let transport = ScriptedTransport([])
        let snapshot = try await Self.crawler(root, transport, RecordedPause()).crawl()
        #expect(transport.asked.isEmpty)
        #expect(try Self.lines(root, snapshot.path) == [#"{"saved": 1}"#])
    }

    @Test
    internal func `D-155 a title with a plus sign is sent encoded`() {
        let url = WikipediaCrawler.url([("titles", "C++|A&B")])
        #expect(url.absoluteString.contains("titles=C%2B%2B%7CA%26B"))
        #expect(Self.items(url)["titles"] == "C++|A&B")
        #expect(url.absoluteString.hasPrefix("https://en.wikipedia.org/w/api.php?action=query"))
    }

    @Test
    internal func `D-155 the snapshot is gzip that other tools read`() throws {
        let data = Data("one\ntwo\n".utf8)
        let packed = try GzipWriter.gzip(data)
        #expect(GzipFile.inflate(packed) == data)
        #expect(GzipWriter.crc32(of: Data("123456789".utf8)) == 0xCBF4_3926)
        #expect(Array(packed.prefix(4)) == [0x1F, 0x8B, 0x08, 0x00])
    }
    @Test
    internal func `D-154 every request carries the tool's User-Agent`() async throws {
        let root = try TemporaryRoot()
        let transport = ScriptedTransport([Self.list(["A"]), Self.leads(["A"])])
        _ = try await Self.crawler(root, transport, RecordedPause()).crawl()
        // D-210: the repository's URL, then the owner's no-reply address.
        let form = try Regex(
            #"pronounce-pipeline/[0-9.]+ \(\+https://github\.com/[^ ()]+; "#
                + #"[^ ()]+@users\.noreply\.github\.com\)"#)
        #expect(transport.userAgents.count == 2)
        #expect(transport.userAgents.allSatisfy { $0.wholeMatch(of: form) != nil })
    }

    @Test
    internal func `D-155 a crawl never replaces a snapshot of its date (R2-36)`() async throws {
        let root = try TemporaryRoot()
        let path = "data/raw/wikipedia/wikipedia-2026-12-16.jsonl.gz"
        try root.write(Data("kept".utf8), to: path)
        let transport = ScriptedTransport([Self.list(["A"]), Self.leads(["A"])])
        await #expect(throws: PipelineError.self) {
            _ = try await Self.crawler(root, transport, RecordedPause()).crawl()
        }
        #expect(transport.asked.isEmpty)
        let kept = FileManager.default.contents(atPath: root.url.appendingPathComponent(path).path)
        #expect(kept == Data("kept".utf8))
    }

    @Test
    internal func `D-155 a batch cut off part way leaves no file in the work folder (R2-37)`()
        async throws
    {
        let root = try TemporaryRoot()
        let transport = ScriptedTransport([
            Self.list(["A", "B"]), Self.leads(["A"], next: "7|8"),
            .failure(.downloadFailed(url: "u", reason: "cut off")),
        ])
        await #expect(throws: PipelineError.self) {
            _ = try await Self.crawler(root, transport, RecordedPause()).crawl()
        }
        let work = root.url.appendingPathComponent("data/raw/wikipedia/work").path
        let files = (try? FileManager.default.contentsOfDirectory(atPath: work)) ?? []
        #expect(!files.contains { $0.hasPrefix("leads-") })
        #expect(files.contains("titles.txt"))
    }
}
