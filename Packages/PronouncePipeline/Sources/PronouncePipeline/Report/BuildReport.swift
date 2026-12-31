import PronounceKit
import PronounceStore

/// The build's report, `data/out/report.md` (REQ-OUT-2, REQ-OUT-3).
internal struct BuildReport {
    /// The dictionary's data version: the manifest's date, with its revision when it has one
    /// (D-97, D-212).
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

    /// The AI answers checked against the same name inside a sourced entry (D-366).
    internal var insideNames: InsideNameCheck {
        InsideNameCheck(entries: merged.entries.map(\.entry))
    }

    /// The report's text.
    internal var markdown: String {
        let prons = merged.entries.reduce(0) { $0 + $1.entry.pronunciations.count }
        var lines = [
            "# Build report", "",
            "Data version \(dataVersion): \(merged.entries.count + rare.names) entries, "
                + "\(prons + rare.pronunciations) "
                + "pronunciations, \(merged.searchKeys.count + rare.names) search keys.",
            "",
        ]
        lines += sourceSection() + mergeSection() + disagreementSection()
        lines += ["## Coverage (REQ-OUT-3, D-116)", ""] + coverage.markdown(lists)
        lines += [""] + coverage.notesComparison(lists)
        return lines.joined(separator: "\n") + "\n"
    }

    /// The names that were merged in batches, which no entry of the merge's result is.
    private var rare: RareTotals { merged.rare }

    /// The native forms left out, those of the names merged in batches too.
    private var nativesLeftOut: NativeCounts {
        var counts = merged.nativesLeftOut
        counts.add(rare.nativesLeftOut)
        return counts
    }

    /// How many entries got an accent or lost one, by the reason.
    private var accentCounts: String {
        let counts = Dictionary(grouping: merged.accents + rare.accents, by: \.reason)
            .mapValues(\.count)
        return AccentChange.Reason.allCases.map { "\($0.rawValue) \(counts[$0] ?? 0)" }
            .joined(separator: "; ")
    }

    /// Counts values, ordered by count, then by value in code-point order.
    ///
    /// - Parameters:
    ///   - values: The values.
    ///   - others: Counts of further values.
    /// - Returns: Each value with its count.
    private static func counted(_ values: [String], adding others: [String: Int] = [:])
        -> [(value: String, count: Int)]
    {
        var counts = others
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

    /// What the end of the merge did: the possessives left out, the words cut from longer names,
    /// and the category step (REQ-MRG-11, REQ-MRG-12, REQ-CAT-8).
    ///
    /// - Returns: The lines.
    private func endOfMergeLines() -> [String] {
        let topics = merged.questions.count { $0.list == .topicEntries }
        let counts = merged.categoryCounts
        return [
            "- Possessives left out, which the lookup answers (REQ-MRG-11, D-400): "
                + "\(merged.possessivesLeftOut)",
            "- Misspellings left out (REQ-MRG-17, D-538): \(merged.misspellings.count)",
            "- Words that stood only inside longer names (REQ-MRG-12, D-401): "
                + "\(merged.innerWords)",
            "- Accepted answers of the category pass: \(counts.spellings) spellings and "
                + "\(counts.topics) topics; \(counts.staleSounds) name a sound that is gone "
                + "(REQ-CAT-4), and \(counts.differing) lack a kind that a source decides for "
                + "the same spelling (REQ-CAT-8)",
            "- Words the review split by part of speech or meaning, and left whole (REQ-REV-4): "
                + "\(merged.review.split) and \(merged.review.whole); "
                + "\(merged.review.questions.count) still to be asked (REQ-REV-1); answers' sounds "
                + "that are gone: \(merged.review.staleSounds)",
            merged.descriptions.reportLine,
            "- Still to be asked (REQ-CAT-3): \(merged.questions.count - topics) spellings and "
                + "\(topics) topics, `\(PipelineConstants.uncategorizedPath)`",
        ]
    }

    /// What the merge left out, set apart, or spelled otherwise, each as a sentence.
    ///
    /// - Returns: The lines.
    private func leftOutLines() -> [String] {
        [
            "",
            "Original-language pronunciations left out, their entry having no American one "
                + "(D-150): \(merged.originalsLeftOut).",
            "",
            "Native forms left out (REQ-MRG-13): of a language that the name's English entry does "
                + "not name (D-475) \(nativesLeftOut.ofOtherOrigin); of the AI's, a source "
                + "saying otherwise, \(nativesLeftOut.overruled); over the limits of a name "
                + "(D-474) \(nativesLeftOut.overLimit); of another name, which an accent or "
                + "a sign parts from it (D-521), \(nativesLeftOut.ofOtherName); Wikidata's "
                + "that two reviewers struck out (REQ-REV-16) \(nativesLeftOut.struckOut).",
            "",
            "Entries spelled as English text spells them at the end (REQ-MRG-8, D-508, D-512), "
                + "listed in \(PipelineConstants.accentsPath): \(accentCounts).",
            "",
            "Chinese names said by the pinyin table (REQ-MRG-14): first \(merged.pinyin.first), "
                + "after the name's own sound \(merged.pinyin.second); names with a Chinese form "
                + "that are not pinyin \(merged.pinyin.unread); sounds only the AI gave that it "
                + "replaced \(merged.pinyin.replaced).",
            "",
            "Entries that stand apart from another of their merge key and kind, sharing no "
                + "American pronunciation with it: in capitals only (D-189) "
                + "\(merged.capitalsApart + rare.capitalsApart); with accents (D-227) "
                + "\(merged.accentsApart + rare.accentsApart).",
            "",
            "AI place answers left out, a place record from another source having their "
                + "context (D-352): \(merged.generatedPlacesLeftOut).",
            "",
            "AI answers left out for names that Wiktionary only reconstructs (D-521): "
                + "\(merged.unwrittenNamesLeftOut + rare.unwrittenNamesLeftOut).",
            "",
            "AI answers of one word whose consonants differ from the same name standing as a "
                + "word inside a sourced entry of several words (D-366): "
                + "\(insideNames.differing) of \(insideNames.compared) compared.",
        ]
    }

    /// The merge's section: entries by kind, in the order of P-ENT-1 (R1-54), pronunciations by
    /// label and by number of source families, what was left out or set apart, and what the
    /// drop list removed.
    ///
    /// - Returns: The section's lines.
    private func mergeSection() -> [String] {
        let entries = merged.entries.map(\.entry)
        let prons = entries.flatMap(\.pronunciations)
        var lines = ["## Merge", "", "### Entries by kind", ""]
        for kind in EntryKind.allCases.sorted() {
            let others = kind == .name ? rare.names : 0
            lines.append("- \(kind.code): \(entries.count { $0.kind == kind } + others)")
        }
        lines += ["", "### The end of the merge", ""] + endOfMergeLines()
        lines += ["", "### Pronunciations by label", ""]
        for (label, count) in Self.counted(prons.map(\.label.code), adding: rare.labels) {
            lines.append("- \(label): \(count)")
        }
        lines += ["", "### Pronunciations by number of source families", ""]
        var families = rare.families
        for pron in prons {
            families[pron.familyCount, default: 0] += 1
        }
        for (count, number) in families.sorted(by: { $0.key < $1.key }) {
            lines.append("- \(count): \(number)")
        }
        return lines + leftOutLines() + [""] + reviewSection() + dropSection()
    }

    /// The drop list's section: every row with the pronunciation it removed and each source
    /// that gave it (REQ-OUT-2, REQ-MRG-10, D-188).
    ///
    /// A row removes every form of its sound (D-208), so the forms removed are listed where
    /// there is more than the row's own.
    ///
    /// - Returns: The section's lines.
    private func dropSection() -> [String] {
        var lines = [
            "### Pronunciations removed by the drop list (REQ-MRG-10, D-188)", "",
            "\(merged.dropped.count) rows of `\(PipelineConstants.dropListPath)`.", "",
        ]
        guard !merged.dropped.isEmpty else {
            return lines
        }
        lines += [
            "| Spelling | Kind | Context | Language | Removed | Sources | Entry | Reason | Link |",
            "|---|---|---|---|---|---|---|---|---|",
        ]
        for drop in merged.dropped {
            let row = drop.row
            let cells = [
                row.spelling, row.kind.code, row.context, row.language.code,
                drop.texts.joined(separator: ", "),
                drop.sources.map(\.rawValue).joined(separator: ", "),
                drop.leftNothing ? "not made: nothing was left" : "kept", row.reason, row.link,
            ]
            lines.append("| " + cells.joined(separator: " | ") + " |")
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
