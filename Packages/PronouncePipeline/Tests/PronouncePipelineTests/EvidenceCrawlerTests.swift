import Foundation
import PronounceKit
import Testing

@testable import PronouncePipeline

/// Tests of `fetch evidence` against a scripted transport (REQ-REV-8, P-REV-9, REQ-SRC-4).
internal struct EvidenceCrawlerTests {
    /// The value of one parameter of an address.
    ///
    /// - Parameters:
    ///   - name: The parameter.
    ///   - url: The address.
    /// - Returns: The value, or nil.
    private static func value(_ name: String, in url: URL) -> String? {
        URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems?
            .first { $0.name == name }?.value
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
    ) -> EvidenceCrawler {
        EvidenceCrawler(
            transport: transport, pause: pause, root: root.url, date: "2026-12-23"
        ) { _ in
            // The steps reported are not checked here.
        }
    }

    @Test
    internal func `REQ-REV-8 leads are asked 50 a request, then pages of meanings whole`()
        async throws
    {
        let root = try TemporaryRoot()
        let transport = ScriptedTransport([
            .body(
                EvidenceFixture.answer(
                    [
                        EvidenceFixture.page("Arlberg", "The '''Arlberg''' is a massif."),
                        EvidenceFixture.meanings("Albus", "'''Albus''' may be:"),
                    ],
                    redirects: ["Arlberg Pass": "Arlberg"])),
            .body(EvidenceFixture.answer([EvidenceFixture.missing("Title 51")])),
            .body(
                EvidenceFixture.answer([
                    EvidenceFixture.meanings("Albus", "* [[Albus (coin)]], a coin")
                ])),
        ])
        let pause = RecordedPause()
        let titles = ["Arlberg Pass", "Albus"] + (3...51).map { "Title \($0)" }
        let made = try await Self.crawler(root, transport, pause).crawl(titles)
        #expect(
            made.path == "data/raw/wikipedia_evidence/wikipedia-evidence-2026-12-23.jsonl.gz")
        // The whole page is read, though the snapshot has its first section too: it comes last.
        var saved = WikipediaEvidence()
        let stream = GzipLineStream(
            url: root.url.appendingPathComponent(made.path), path: made.path)
        try stream.forEachLine { line throws(PipelineError) in
            try saved.read(line)
        }
        #expect(saved.page("Albus")?.meanings.map(\.text) == ["Albus (coin), a coin"])
        let asked = transport.asked
        #expect(asked.count == 3)
        #expect(Self.value("titles", in: asked[0])?.split(separator: "|").count == 50)
        #expect(asked.allSatisfy { Self.value("redirects", in: $0) == "1" })
        #expect(asked.allSatisfy { Self.value("maxlag", in: $0) == "5" })
        #expect(asked.map { Self.value("rvsection", in: $0) } == ["0", "0", nil])
        #expect(Self.value("titles", in: asked[2]) == "Albus")
        #expect(transport.userAgents.allSatisfy { $0 == PipelineConstants.userAgent })
        // A few seconds between requests, though the server asked for nothing.
        #expect(pause.asked == [3, 3, 3])
        #expect(
            !FileManager.default.fileExists(
                atPath: root.url.path + "/data/raw/wikipedia_evidence/work"))
    }

    @Test
    internal func `REQ-REV-8 a server that refuses twice stops it, and the next run goes on`()
        async throws
    {
        let root = try TemporaryRoot()
        let titles = (1...51).map { "Title \($0)" }
        let busy = ScriptedTransport.Answer.failure(.serverBusy(url: "u", retryAfter: 60))
        let first = ScriptedTransport([
            .body(EvidenceFixture.answer([EvidenceFixture.missing("Title 1")])), busy, busy, busy,
        ])
        let pause = RecordedPause()
        await #expect(throws: PipelineError.serverBusy(url: "u", retryAfter: 60)) {
            _ = try await Self.crawler(root, first, pause).crawl(titles)
        }
        #expect(first.asked.count == 3)
        // What the server asked for is waited out once.
        #expect(pause.asked == [3, 3, 60])
        let second = ScriptedTransport([
            .body(EvidenceFixture.answer([EvidenceFixture.missing("Title 51")]))
        ])
        _ = try await Self.crawler(root, second, RecordedPause()).crawl(titles)
        #expect(second.asked.map { Self.value("titles", in: $0) } == ["Title 51"])
    }

    @Test
    internal func `REQ-REV-8 lag is waited out, and does not count as a refusal`() async throws {
        let root = try TemporaryRoot()
        let lag = ScriptedTransport.Answer.body(#"{"error": {"code": "maxlag", "info": "i"}}"#)
        let transport = ScriptedTransport([
            lag, lag, lag, .body(EvidenceFixture.answer([EvidenceFixture.missing("A")])),
        ])
        let pause = RecordedPause()
        _ = try await Self.crawler(root, transport, pause).crawl(["A"])
        #expect(pause.asked == [3, 5, 5, 5])
    }

    @Test
    internal func `REQ-REV-8 fetch evidence asks for what no pinned snapshot answers`()
        async throws
    {
        let root = try TemporaryRoot()
        try EvidenceFixture.write(
            [
                EvidenceFixture.entry("Arlberg", .place, "Pass in Austria"),
                EvidenceFixture.entry("eutectic", .science, "Mixture"),
                EvidenceFixture.entry("Geralt", .fiction, "Witcher", context: "The Witcher"),
                EvidenceFixture.article("Casula", .place, "Suburb"),
                EvidenceFixture.article("Ed Koch", .person, "Mayor"),
            ],
            to: root)
        let snapshot = try GzipWriter.gzip(
            Data((EvidenceFixture.answer([EvidenceFixture.missing("Arlberg")]) + "\n").utf8))
        try root.writeManifest(["wikipedia_evidence": ("old.jsonl.gz", snapshot)])
        try root.write(snapshot, to: "data/raw/wikipedia_evidence/old.jsonl.gz")
        let transport = ScriptedTransport([
            .body(EvidenceFixture.answer([EvidenceFixture.missing("Eutectic")]))
        ])
        let command = try #require(
            try PipelineTool.parseAsRoot(["fetch", "evidence", "--root", root.url.path])
                as? FetchCommand)
        try await command.run(transport: transport, pause: RecordedPause(), date: "2026-12-23")
        #expect(
            transport.asked.map { Self.value("titles", in: $0) }
                == ["Eutectic|Geralt|The Witcher|Casula"])
    }

    @Test
    internal func `REQ-REV-8 what is left open is asked once more, into a snapshot of its own`()
        async throws
    {
        let root = try TemporaryRoot()
        let entry = try #require(
            DescribedEntry(
                EvidenceFixture.entry("Jotunheim", .place, "Mountains in Norway"), popularity: 1))
        var known = WikipediaEvidence()
        try known.read(
            Data(
                EvidenceFixture.answer([
                    EvidenceFixture.page("Jotunheim", "'''Jotunheim''' is a land of giants.")
                ]).utf8))
        let transport = ScriptedTransport([
            .body(
                EvidenceFixture.answer([
                    EvidenceFixture.meanings(
                        "Jotunheim (disambiguation)", "* [[Jotunheimen]], mountains in Norway")
                ])),
            .body(EvidenceFixture.answer([EvidenceFixture.page("Jotunheimen", "Mountains.")])),
            .body(EvidenceFixture.answer([EvidenceFixture.page("Jotunheim", "Giants.")])),
        ])
        let made = try await Self.crawler(root, transport, RecordedPause())
            .crawlCloser([entry], titles: ["New"], known: known)
        #expect(made.path.hasSuffix("/wikipedia-evidence-2026-12-23-closer.jsonl.gz"))
        #expect(
            transport.asked.map { Self.value("titles", in: $0) }
                == ["New|Jotunheim (disambiguation)", "Jotunheimen", "Jotunheim"])
        #expect(transport.asked.allSatisfy { Self.value("rvsection", in: $0) == nil })
    }

    @Test
    internal func `REQ-REV-8 a run that goes on asks again when its titles have changed`()
        async throws
    {
        let root = try TemporaryRoot()
        let entries = try ["Alpha", "Beta"].map { spelling in
            try #require(
                DescribedEntry(
                    EvidenceFixture.entry(spelling, .place, "Mountains"), popularity: 1))
        }
        var known = WikipediaEvidence()
        try known.read(
            Data(
                EvidenceFixture.answer([
                    EvidenceFixture.page("Alpha", "A letter."),
                    EvidenceFixture.page("Beta", "A letter."),
                ]).utf8))
        let first = ScriptedTransport([
            .body(EvidenceFixture.answer([EvidenceFixture.missing("Alpha (disambiguation)")])),
            .failure(.downloadFailed(url: "u", reason: "cut off")),
        ])
        await #expect(throws: PipelineError.self) {
            _ = try await Self.crawler(root, first, RecordedPause())
                .crawlCloser([entries[0]], titles: [], known: known)
        }
        // An accepted chunk settled Alpha since then, and Beta is open now.
        let second = ScriptedTransport([
            .body(EvidenceFixture.answer([EvidenceFixture.missing("Beta (disambiguation)")])),
            .body(EvidenceFixture.answer([EvidenceFixture.page("Beta", "A letter.")])),
        ])
        _ = try await Self.crawler(root, second, RecordedPause())
            .crawlCloser([entries[1]], titles: [], known: known)
        #expect(
            second.asked.map { Self.value("titles", in: $0) } == ["Beta (disambiguation)", "Beta"])
    }

    @Test
    internal func `REQ-REV-8 an answer in parts keeps the page's text and properties`() throws {
        let text = ##""revisions": [{"revid": 1, "slots": {"main": {"content": "* A coin"}}}]"##
        let mark = ##""pageprops": {"disambiguation": ""}"##
        for (one, other) in [(mark, text), (text, mark)] {
            var evidence = WikipediaEvidence()
            let first =
                ##"{"continue": {"rvcontinue": "1|2"}, "query": {"pages": [{"title": "Albus", "##
                + one + "}]}}\n"
            let second = ##"{"query": {"pages": [{"title": "Albus", "## + other + "}]}}\n"
            // Each line is read on its own, as from a snapshot.
            try evidence.read(Data(first.utf8))
            try evidence.read(Data(second.utf8))
            let page = try #require(evidence.page("Albus"))
            #expect(page.isDisambiguation)
            #expect(page.meanings.map(\.text) == ["A coin"])
            // Asked for again later, it is what the later batch says.
            try evidence.read(
                Data(EvidenceFixture.answer([EvidenceFixture.page("Albus", "A wizard.")]).utf8))
            #expect(evidence.page("Albus")?.isDisambiguation == false)
        }
    }

    @Test
    internal func `REQ-REV-8 a later snapshot of a day has a number, and replaces none`()
        async throws
    {
        let root = try TemporaryRoot()
        let folder = "data/raw/wikipedia_evidence/wikipedia-evidence-2026-12-23"
        for made in ["\(folder).jsonl.gz", "\(folder)-2.jsonl.gz", "\(folder)-3.jsonl.gz"] {
            let transport = ScriptedTransport([
                .body(EvidenceFixture.answer([EvidenceFixture.missing(made)]))
            ])
            let crawler = Self.crawler(root, transport, RecordedPause())
            #expect(try await crawler.crawl(["A"]).path == made)
        }
        let first = try Data(contentsOf: root.url.appendingPathComponent("\(folder).jsonl.gz"))
        let last = try Data(contentsOf: root.url.appendingPathComponent("\(folder)-3.jsonl.gz"))
        #expect(first != last)
    }

    @Test
    internal func `REQ-REV-8 a title begins with a capital and has none of the API's marks`() {
        #expect(WikipediaEvidence.title(of: "eutectic") == "Eutectic")
        #expect(WikipediaEvidence.title(of: "élan") == "Élan")
        #expect(WikipediaEvidence.title(of: "A|B") == nil)
        #expect(WikipediaEvidence.title(of: "") == nil)
    }
}
