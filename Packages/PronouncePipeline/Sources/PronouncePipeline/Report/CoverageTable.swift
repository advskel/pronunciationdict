import Foundation
import PronounceKit
import PronounceStore

/// The report's coverage table: the share of each test list whose spelling has an entry, for
/// each source alone, for each family of two, and for all together, beside the design notes'
/// figures (REQ-OUT-3, D-116).
internal struct CoverageTable {
    /// The characters that split a place of several words (D-116).
    private static let wordSeparators: Set<Character> = [" ", "-"]

    /// How many hundredths a share is written with.
    private static let percent = 100.0

    /// The columns: a title and the spellings, in small letters, that the column has.
    internal let columns: [(title: String, spellings: Set<String>)]

    /// Makes the columns from the records and the merged entries.
    ///
    /// - Parameters:
    ///   - records: Every record with its source.
    ///   - entries: The merged entries.
    internal init(records: [SourcedRecord], entries: [IndexedEntry]) {
        var bySource: [SourceCode: Set<String>] = [:]
        for sourced in records {
            bySource[sourced.source, default: []].insert(sourced.record.spelling.lowercased())
        }
        let sources = PipelineConstants.sourcesByRank.filter { bySource[$0] != nil }
        var built = sources.map { (title: $0.rawValue, spellings: bySource[$0] ?? []) }
        var families: [String: [SourceCode]] = [:]
        for source in sources {
            families[
                PipelineConstants.sourceProfiles[source]?.family ?? source.rawValue, default: []
            ]
            .append(source)
        }
        for source in sources {
            let family = PipelineConstants.sourceProfiles[source]?.family ?? source.rawValue
            guard let members = families[family], members.count > 1, members.first == source
            else {
                continue
            }
            let union = members.reduce(into: Set<String>()) { $0.formUnion(bySource[$1] ?? []) }
            built.append((title: "\(family) family", spellings: union))
        }
        let all = Set(entries.map { $0.entry.spelling.lowercased() })
        built.append((title: "all", spellings: all))
        columns = built
    }

    /// The share of a list whose spelling has an entry, in percent (D-116).
    ///
    /// - Parameters:
    ///   - items: The list.
    ///   - isPlace: Whether a spelling of several words is also covered when each word is.
    ///   - spellings: The spellings an entry has, in small letters.
    /// - Returns: The share, from 0 to 100; 0 for an empty list.
    internal static func share(_ items: [String], isPlace: Bool, in spellings: Set<String>)
        -> Double
    {
        guard !items.isEmpty else {
            return 0
        }
        let covered = items.count { item in
            let lowered = item.lowercased()
            if spellings.contains(lowered) {
                return true
            }
            let words = lowered.split { wordSeparators.contains($0) }
            return isPlace && words.count > 1 && words.allSatisfy { spellings.contains(String($0)) }
        }
        return Double(covered) / Double(items.count) * percent
    }

    /// Writes a share with one decimal.
    ///
    /// - Parameter share: The share, in percent.
    /// - Returns: The text.
    private static func format(_ share: Double) -> String {
        String(format: "%.1f", share)
    }

    /// The table in Markdown.
    ///
    /// - Parameter lists: The test lists.
    /// - Returns: The table's lines.
    internal func markdown(_ lists: [TestList]) -> [String] {
        let titles =
            ["Test list", "n"] + columns.map(\.title)
            + ["notes: Misaki only", "notes: CMUdict only", "notes: all five"]
        var lines = [
            "| " + titles.joined(separator: " | ") + " |",
            "|" + String(repeating: "---|", count: titles.count),
        ]
        for list in lists {
            let notes = list.notes
            let items = list.items
            guard !items.isEmpty else {
                let missing = Array(repeating: "missing until M18", count: columns.count)
                lines.append(
                    "| " + ([list.title, "—"] + missing + notes).joined(separator: " | ") + " |")
                continue
            }
            let shares = columns.map { column in
                Self.format(Self.share(items, isPlace: list.isPlace, in: column.spellings))
            }
            let cells = [list.title, items.count.formatted()] + shares + notes
            lines.append("| " + cells.joined(separator: " | ") + " |")
        }
        return lines
    }
}
