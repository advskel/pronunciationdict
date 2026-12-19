import Foundation
import PronounceKit
import PronounceStore
import Testing

@testable import PronounceFlow

/// A benchmark of the suggestions on the full dictionary, outside the gate (P-DEV-3, P-DEV-6,
/// REQ-DEV-9, D-240).
///
/// A tool, not a test of a requirement (R1-14): it runs only when `PRONOUNCE_FLOW_BENCHMARK`
/// names a file, and writes its figures there; only the test of how its long names are made
/// runs in the gate. Run it in release, as the app runs:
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

    /// The lowest popularity of a long key that a missing name is made from.
    private static let common = 100

    /// The fewest letters of such a long key.
    private static let longKey = 10

    /// Every how many long keys one is taken.
    private static let longStride = 3

    /// The group of long names the dictionary lacks, in the report.
    private static let missingGroup = "long names the dictionary lacks"

    /// Long names the dictionary lacks (D-276, R3-35): each is the first half of one long,
    /// common key and the second half of another, so it reads like a name, is no key, and has
    /// few keys near it, the typo walk's dearest case.
    ///
    /// - Parameter rows: The dictionary's keys.
    /// - Returns: The names, none of them a key.
    internal static func missingNames(_ rows: [SearchKeyRow]) -> [String] {
        let keys = Set(rows.map(\.key))
        let long = rows.filter { row in
            row.popularity >= common && row.key.count >= longKey
                && row.key.allSatisfy { $0.isASCII && $0.isLetter }
        }
        .enumerated()
        .filter { $0.offset.isMultiple(of: longStride) }
        .map(\.element.key)
        return zip(long, long.dropFirst()).map { first, second in
            String(first.prefix(first.count / 2)) + String(second.dropFirst(second.count / 2))
        }
        .filter { !keys.contains($0) }
    }

    /// A text as it is typed letter by letter: after each keystroke.
    ///
    /// - Parameter text: The text.
    /// - Returns: Its beginnings, from one letter to the whole.
    internal static func keystrokes(of text: String) -> [String] {
        text.indices.map { String(text[...$0]) }
    }

    /// The queries timed, by kind: prefixes, typos, two words, and long names the dictionary
    /// lacks, typed letter by letter (P-DEV-3, D-276).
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
        let missing = missingNames(rows).flatMap(keystrokes(of:))
        return [
            ("prefix", prefixes), ("typo", typos), ("two words", words), (missingGroup, missing),
        ]
    }

    /// The figures of some times: percentiles and the worst, in milliseconds.
    ///
    /// - Parameter times: The times.
    /// - Returns: A line of figures.
    private static func figures(_ times: [Duration]) -> String {
        let sorted = times.sorted()
        guard !sorted.isEmpty else {
            return "n 0"
        }
        let parts = percentiles.map { percent in
            let place = min(sorted.count - 1, sorted.count * percent / hundred)
            return "p\(percent) \(milliseconds(sorted[place]))"
        }
        return (parts + ["worst \(milliseconds(sorted.last ?? .zero))", "n \(sorted.count)"])
            .joined(separator: ", ")
    }

    /// Times the suggestions for some queries, one after another.
    ///
    /// - Parameters:
    ///   - queries: The queries.
    ///   - search: The search.
    /// - Returns: Each query's time, in the queries' order.
    /// - Throws: `DictionaryReadError` when the dictionary cannot be read.
    private static func times(of queries: [String], in search: SuggestionSearch)
        async throws -> [Duration]
    {
        let clock = ContinuousClock()
        var times: [Duration] = []
        for query in queries {
            let start = clock.now
            _ = try await search.suggestions(for: query)
            times.append(start.duration(to: clock.now))
        }
        return times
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

    @Test
    internal func `D-276 the benchmark's long names are no keys and are typed letter by letter`() {
        let keys = ["cunningham", "montgomery", "richardson", "washington", "williamson"]
        let rows = keys.map { SearchKeyRow(key: $0, popularity: 150, display: $0) }
        // Every third long key, each joined with the next one taken.
        #expect(Self.missingNames(rows) == ["cunnington"])
        #expect(
            Self.keystrokes(of: "cunniton") == [
                "c", "cu", "cun", "cunn", "cunni", "cunnit", "cunnito", "cunniton",
            ])
        // A made-up name that is a key, a short key, and a rare key give no name.
        let taken = rows + [SearchKeyRow(key: "cunnington", popularity: 1, display: "cunnington")]
        #expect(Self.missingNames(taken.sorted { $0.key < $1.key }).isEmpty)
        let short = ["cunning", "washing"].map { key in
            SearchKeyRow(key: key, popularity: 150, display: key)
        }
        #expect(Self.missingNames(short).isEmpty)
        let rare = keys.map { SearchKeyRow(key: $0, popularity: 99, display: $0) }
        #expect(Self.missingNames(rare).isEmpty)
        let groups = Self.queries(rows)
        #expect(groups.map(\.0) == ["prefix", "typo", "two words", Self.missingGroup])
        #expect(groups.last?.1.count == "cunnington".count)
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
            let times = try await Self.times(of: queries, in: search)
            all += times
            lines.append("\(kind): \(Self.figures(times))")
            if kind == Self.missingGroup {
                // R3-35: the keystrokes past the longest prefix timed above, where no key
                // starts with the text any more and the typo walk works hardest.
                let from = Self.prefixLengths.upperBound
                let late = zip(queries, times).filter { $0.0.count >= from }.map(\.1)
                lines.append("\(kind), from letter \(from): \(Self.figures(late))")
            }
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
        let early = Array(Self.queries(rows)[0].1.prefix(Self.hundred * Self.stride))
        let before = try await Self.times(of: early, in: fallback)
        lines.append("before the list (REQ-READ-6): \(Self.figures(before))")
        for query in ["worc", "peabody ma", "ja", "ro", "koch ed", "worcetser", "s m"] {
            lines.append("\(query): \(try await search.suggestions(for: query))")
        }
        try lines.joined(separator: "\n").write(
            to: URL(fileURLWithPath: path), atomically: true, encoding: .utf8)
    }
}
