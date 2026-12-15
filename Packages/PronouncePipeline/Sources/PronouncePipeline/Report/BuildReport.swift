import PronounceKit
import PronounceStore

/// The build's report, `data/out/report.md` (REQ-OUT-2, REQ-OUT-3).
internal struct BuildReport {
    /// The manifest's date, the dictionary's data version.
    internal let dataVersion: String

    /// What each source gave, in import order.
    internal let sources: [SourceStats]

    /// What each name list the merge uses gave: its rows, its names, and the rows that could
    /// not be read, which are counted here as a source's are (REQ-IMP-2, R1-51).
    internal let nameLists: [SourceStats]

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
        lines += [""] + coverage.notesComparison(lists)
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

    /// One row of the sources' table or the name lists' table.
    ///
    /// - Parameter stats: What a source or a list gave.
    /// - Returns: The row.
    private static func row(_ stats: SourceStats) -> String {
        "| \(stats.code) | \(stats.rowsRead) | \(stats.recordsWritten) | \(stats.rejects.count) |"
    }

    /// The sources' section: rows read, records written, the null values skipped (R1-37), and
    /// rejections by reason and by unreadable symbol, for the sources and for the name lists
    /// (R1-51).
    ///
    /// - Returns: The section's lines.
    private func sourceSection() -> [String] {
        var lines = [
            "## Sources", "", "| Source | Rows read | Records written | Rejected or skipped |",
            "|---|---|---|---|",
        ]
        lines += sources.map(Self.row)
        let nulls = sources.filter { $0.nullsSkipped > 0 }.map { "\($0.code) \($0.nullsSkipped)" }
        lines += [
            "",
            "Null values skipped, which are not rows rejected (`05` §3): "
                + (nulls.isEmpty ? "none" : nulls.joined(separator: ", ")) + ".",
        ]
        lines += [
            "", "### Name lists", "", "| List | Rows read | Names read | Rejected |",
            "|---|---|---|---|",
        ]
        lines += nameLists.map(Self.row)
        lines += ["", "### Rejections by reason", ""]
        for source in sources + nameLists {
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
        return lines + infoboxSection() + [""]
    }

    /// Every infobox name of Wikipedia's articles, with its count and the kind it gave, most
    /// used first, for review (REQ-OUT-2, D-167).
    ///
    /// - Returns: The section's lines, none when no source gave infoboxes.
    private func infoboxSection() -> [String] {
        var lines: [String] = []
        for source in sources where !source.infoboxes.isEmpty {
            lines += [
                "", "### \(source.code): kinds by infobox (D-167)", "",
                "| Infobox | Articles | Kind |", "|---|---|---|",
            ]
            let ordered = source.infoboxes.sorted { lhs, rhs in
                lhs.value.count != rhs.value.count
                    ? lhs.value.count > rhs.value.count : lhs.key.precedesInCodePoints(rhs.key)
            }
            lines += ordered.map { "| \($0.key) | \($0.value.count) | \($0.value.kind.code) |" }
        }
        return lines
    }

    /// The merge's section: entries by kind, in the order of P-ENT-1 (R1-54), pronunciations by
    /// label and by number of source families.
    ///
    /// - Returns: The section's lines.
    private func mergeSection() -> [String] {
        let entries = merged.entries.map(\.entry)
        let prons = entries.flatMap(\.pronunciations)
        var lines = ["## Merge", "", "### Entries by kind", ""]
        for kind in EntryKind.allCases.sorted() {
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
        lines += [
            "",
            "Original-language pronunciations left out, their entry having no American one "
                + "(D-150): \(merged.originalsLeftOut).",
        ]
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
