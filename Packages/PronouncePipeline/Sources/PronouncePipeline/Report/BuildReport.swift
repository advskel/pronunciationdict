import PronounceKit
import PronounceStore

/// The build's report, `data/out/report.md` (REQ-OUT-2, REQ-OUT-3).
internal struct BuildReport {
    /// The manifest's date, the dictionary's data version.
    internal let dataVersion: String

    /// What each source gave, in import order.
    internal let sources: [SourceStats]

    /// The merge's result.
    internal let merged: MergeResult

    /// The disagreements between sources (D-118).
    internal let disagreements: Disagreements

    /// The coverage table's columns (D-116).
    internal let coverage: CoverageTable

    /// The test lists (D-116).
    internal let lists: [TestList]

    /// The report's text.
    internal var markdown: String {
        var lines = [
            "# Build report", "",
            "Data version \(dataVersion): \(merged.entries.count) entries, "
                + "\(merged.entries.reduce(0) { $0 + $1.entry.pronunciations.count }) "
                + "pronunciations, \(merged.searchKeys.count) search keys.",
            "",
        ]
        lines += sourceSection() + mergeSection() + disagreementSection()
        lines += ["## Coverage (REQ-OUT-3, D-116)", ""] + coverage.markdown(lists)
        return lines.joined(separator: "\n") + "\n"
    }

    /// Counts values, ordered by count, then by value in code-point order.
    ///
    /// - Parameter values: The values.
    /// - Returns: Each value with its count.
    private static func counted(_ values: [String]) -> [(value: String, count: Int)] {
        var counts: [String: Int] = [:]
        for value in values {
            counts[value, default: 0] += 1
        }
        return counts.map { ($0.key, $0.value) }.sorted { first, second in
            first.count != second.count
                ? first.count > second.count : first.value.precedesInCodePoints(second.value)
        }
    }

    /// The sources' section: rows read, records written, and rejections by reason and by
    /// unreadable symbol.
    ///
    /// - Returns: The section's lines.
    private func sourceSection() -> [String] {
        var lines = [
            "## Sources", "", "| Source | Rows read | Records written | Rejected or skipped |",
            "|---|---|---|---|",
        ]
        for source in sources {
            lines.append(
                "| \(source.code) | \(source.rowsRead) | \(source.recordsWritten) | "
                    + "\(source.rejects.count) |")
        }
        lines += ["", "### Rejections by reason", ""]
        for source in sources {
            for (reason, count) in Self.counted(source.rejects.map(\.reason.description)) {
                lines.append("- \(source.code): \(reason): \(count)")
            }
        }
        lines += ["", "### Rejections by unreadable symbol", ""]
        for source in sources {
            for (symbol, count) in Self.counted(source.rejects.compactMap(\.reason.symbol)) {
                lines.append("- \(source.code): \(symbol): \(count)")
            }
        }
        return lines + [""]
    }

    /// The merge's section: entries by kind, pronunciations by label and by number of source
    /// families.
    ///
    /// - Returns: The section's lines.
    private func mergeSection() -> [String] {
        let entries = merged.entries.map(\.entry)
        let prons = entries.flatMap(\.pronunciations)
        var lines = ["## Merge", "", "### Entries by kind", ""]
        for kind in EntryKind.allCases {
            lines.append("- \(kind.code): \(entries.count { $0.kind == kind })")
        }
        lines += ["", "### Pronunciations by label", ""]
        for (label, count) in Self.counted(prons.map(\.label.code)) {
            lines.append("- \(label): \(count)")
        }
        lines += ["", "### Pronunciations by number of source families", ""]
        let families = prons.map { pron in
            Set(pron.sources.map { PipelineConstants.sourceProfiles[$0]?.family ?? $0.rawValue })
                .count
        }
        for count in Set(families).sorted() {
            lines.append("- \(count): \(families.count { $0 == count })")
        }
        return lines + [""]
    }

    /// The disagreements' section (D-118).
    ///
    /// - Returns: The section's lines.
    private func disagreementSection() -> [String] {
        var lines = [
            "## Disagreements between sources (D-118)", "",
            "\(disagreements.items.count) entries; all of them are in "
                + "`\(PipelineConstants.disagreementsPath)`.",
            "",
        ]
        for (pair, count) in disagreements.countsByPair {
            lines.append("- \(pair): \(count)")
        }
        lines += [
            "", "The most popular:", "", "| Spelling | Kind | Context | Pronunciations |",
            "|---|---|---|---|",
        ]
        let popularity = Dictionary(
            uniqueKeysWithValues: merged.searchKeys.map { ($0.key, $0.popularity) })
        for item in disagreements.mostPopular(popularity) {
            let cells = Disagreements.line(item).split(
                separator: "\t", omittingEmptySubsequences: false)
            lines.append("| " + cells.joined(separator: " | ") + " |")
        }
        return lines + [""]
    }
}
