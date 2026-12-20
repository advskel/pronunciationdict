import Foundation
import PronounceKit
import Testing

@testable import PronounceFlow

/// A benchmark of the suggestions and lookups on the full dictionary, outside the gate
/// (P-DEV-3, P-DEV-4, P-DEV-6, REQ-DEV-9, D-240).
///
/// A tool, not a test of a requirement (R1-14): it runs only when `PRONOUNCE_FLOW_BENCHMARK`
/// names a file, and writes its figures there. Its queries and figures are the Timing check's,
/// which the phone runs (REQ-UI-32, D-369), with a few lines the Mac alone adds. Run it in
/// release, as the app runs:
/// `PRONOUNCE_FLOW_BENCHMARK=/tmp/bench.txt swift test -c release -Xswiftc -enable-testing
/// --package-path Packages/PronounceFlow --filter benchmark`.
internal struct SuggestionBenchmark {
    /// The variable that names the report's file.
    private static let reportVariable = "PRONOUNCE_FLOW_BENCHMARK"

    /// The full dictionary, found from this file's place in the repository.
    private static let dictionaryURL = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent()
        .deletingLastPathComponent()
        .deletingLastPathComponent()
        .deletingLastPathComponent()
        .deletingLastPathComponent()
        .appendingPathComponent("App/Resources/dictionary.sqlite")

    /// How many suggestions the typo walk alone is asked for, and every how many two-word
    /// queries one is taken.
    private static let count = 7

    /// The most full-text matches read, and how many queries are timed before the list.
    private static let hundred = 100

    /// Times the suggestions on the full dictionary and writes the figures.
    ///
    /// - Throws: An error if the dictionary cannot be read or the report written.
    @Test(.enabled(if: ProcessInfo.processInfo.environment[Self.reportVariable] != nil))
    internal func `the suggestions benchmark on the full dictionary`() async throws {
        let path = try #require(ProcessInfo.processInfo.environment[Self.reportVariable])
        let opened = try #require(await OpenedDictionary.open(url: Self.dictionaryURL)).get()
        var lines = try await TimingCheck.report(on: opened, clock: .continuous)
        let loader = KeyListLoader()
        await loader.start(reading: opened.reader)
        let list = try #require(await loader.finished())
        let rows = try await opened.reader.searchKeys(after: nil, limit: Int.max)
        let groups = TimingQueries.groups(rows)
        let clock = ContinuousClock()
        var reads: [Duration] = []
        var walks: [Duration] = []
        for query in groups[2].queries {
            var start = clock.now
            _ = try await opened.reader.fullTextMatches(for: query, limit: Self.hundred)
            reads.append(start.duration(to: clock.now))
            start = clock.now
            _ = list.matcher.typoMatches(of: query, count: Self.count)
            walks.append(start.duration(to: clock.now))
        }
        lines.append("two words, full-text read alone: \(TimingFigures(times: reads).line)")
        lines.append("two words, typo walk alone: \(TimingFigures(times: walks).line)")
        let fallback = SuggestionSearch(reader: opened.reader, keyList: nil)
        var before: [Duration] = []
        for query in groups[0].queries.prefix(Self.hundred * Self.count) {
            let start = clock.now
            _ = try await fallback.suggestions(for: query)
            before.append(start.duration(to: clock.now))
        }
        lines.append("before the list (REQ-READ-6): \(TimingFigures(times: before).line)")
        let search = SuggestionSearch(reader: opened.reader, keyList: list)
        for query in ["worc", "peabody ma", "ja", "ro", "koch ed", "worcetser", "s m"] {
            lines.append("\(query): \(try await search.suggestions(for: query))")
        }
        try lines.joined(separator: "\n").write(
            to: URL(fileURLWithPath: path), atomically: true, encoding: .utf8)
    }
}
