import Foundation
import PronounceKit
import PronounceStore
import Testing

@testable import PronounceFlow

/// A benchmark of the suggestions on the full dictionary, outside the gate (P-DEV-3, P-DEV-6,
/// REQ-DEV-9, D-240).
///
/// A tool, not a test of a requirement (R1-14): it runs only when `PRONOUNCE_FLOW_BENCHMARK`
/// names a file, and writes its figures there. Run it in release, as the app runs:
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

    /// The lowest popularity of a key whose prefixes and typos are timed.
    private static let popular = 150

    /// Every how many popular keys one is taken.
    private static let stride = 7

    /// The shortest and longest prefix timed.
    private static let prefixLengths = 2...8

    /// The percentiles reported.
    private static let percentiles = [50, 95, 99]

    /// A hundred, for percentiles.
    private static let hundred = 100

    /// The queries timed, by kind: prefixes, typos, and two words.
    ///
    /// - Parameter rows: The dictionary's keys.
    /// - Returns: The queries of each kind.
    private static func queries(_ rows: [SearchKeyRow]) -> [(String, [String])] {
        let chosen = rows.filter { row in
            row.popularity >= popular && row.key.count > prefixLengths.lowerBound
        }
        .enumerated()
        .filter { $0.offset.isMultiple(of: stride) }
        .map(\.element.key)
        let prefixes = chosen.flatMap { key in
            prefixLengths.compactMap { $0 <= key.count ? String(key.prefix($0)) : nil }
        }
        let typos = chosen.flatMap { key -> [String] in
            var letters = Array(key)
            let middle = letters.count / 2
            let dropped = String(letters.enumerated().filter { $0.offset != middle }.map(\.element))
            let doubled = String(letters[...middle]) + String(letters[middle...])
            letters.swapAt(middle - 1, middle)
            let swapped = String(letters)
            let first = "q" + key.dropFirst()
            return [dropped, doubled, swapped, first]
        }
        let words = rows.filter { $0.display.contains(" ") }
            .enumerated()
            .filter { $0.offset.isMultiple(of: stride * stride) }
            .compactMap { row -> String? in
                let parts = row.element.display.split(separator: " ")
                guard parts.count > 1, let initial = parts[1].first else {
                    return nil
                }
                return "\(parts[0]) \(initial)"
            }
        return [("prefix", prefixes), ("typo", typos), ("two words", words)]
    }

    /// The figures of some times: percentiles and the worst, in milliseconds.
    ///
    /// - Parameter times: The times.
    /// - Returns: A line of figures.
    private static func figures(_ times: [Duration]) -> String {
        let sorted = times.sorted()
        let parts = percentiles.map { percent in
            let place = min(sorted.count - 1, sorted.count * percent / hundred)
            return "p\(percent) \(milliseconds(sorted[place]))"
        }
        return (parts + ["worst \(milliseconds(sorted.last ?? .zero))", "n \(sorted.count)"])
            .joined(separator: ", ")
    }

    /// A duration in milliseconds, to two places.
    ///
    /// - Parameter duration: The duration.
    /// - Returns: The text.
    private static func milliseconds(_ duration: Duration) -> String {
        let (seconds, attoseconds) = duration.components
        let value = Double(seconds) * 1e3 + Double(attoseconds) / 1e15
        return String(format: "%.2f ms", value)
    }

    /// Times the suggestions on the full dictionary and writes the figures.
    ///
    /// - Throws: An error if the dictionary cannot be read or the report written.
    @Test(.enabled(if: ProcessInfo.processInfo.environment[Self.reportVariable] != nil))
    internal func `the suggestions benchmark on the full dictionary`() async throws {
        let path = try #require(ProcessInfo.processInfo.environment[Self.reportVariable])
        let opened = try #require(await OpenedDictionary.open(url: Self.dictionaryURL)).get()
        let loader = KeyListLoader()
        await loader.start(reading: opened.reader)
        let list = try #require(await loader.finished())
        let rows = try await opened.reader.searchKeys(after: nil, limit: Int.max)
        let load = Self.milliseconds(list.loadTime)
        var lines = ["keys \(rows.count), list \(list.byteCount) bytes, load \(load)"]
        let search = SuggestionSearch(reader: opened.reader, keyList: list)
        let fallback = SuggestionSearch(reader: opened.reader, keyList: nil)
        let clock = ContinuousClock()
        var all: [Duration] = []
        for (kind, queries) in Self.queries(rows) {
            var times: [Duration] = []
            for query in queries {
                let start = clock.now
                _ = try await search.suggestions(for: query)
                times.append(start.duration(to: clock.now))
            }
            all += times
            lines.append("\(kind): \(Self.figures(times))")
        }
        lines.append("all: \(Self.figures(all))")
        let words = Self.queries(rows)[2].1
        var reads: [Duration] = []
        var walks: [Duration] = []
        for query in words {
            var start = clock.now
            _ = try await opened.reader.fullTextMatches(for: query, limit: Self.hundred)
            reads.append(start.duration(to: clock.now))
            start = clock.now
            _ = list.matcher.typoMatches(of: query, count: Self.stride)
            walks.append(start.duration(to: clock.now))
        }
        lines.append("two words, full-text read alone: \(Self.figures(reads))")
        lines.append("two words, typo walk alone: \(Self.figures(walks))")
        var before: [Duration] = []
        for query in Self.queries(rows)[0].1.prefix(Self.hundred * Self.stride) {
            let start = clock.now
            _ = try await fallback.suggestions(for: query)
            before.append(start.duration(to: clock.now))
        }
        lines.append("before the list (REQ-READ-6): \(Self.figures(before))")
        for query in ["worc", "peabody ma", "ja", "ro", "koch ed", "worcetser", "s m"] {
            lines.append("\(query): \(try await search.suggestions(for: query))")
        }
        try lines.joined(separator: "\n").write(
            to: URL(fileURLWithPath: path), atomically: true, encoding: .utf8)
    }
}
