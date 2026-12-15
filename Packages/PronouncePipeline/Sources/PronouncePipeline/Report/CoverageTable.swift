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

    /// The title of the column for all sources together.
    private static let allTitle = "all"

    /// Where the notes' "Misaki only" figure stands among a test list's notes.
    private static let notesMisaki = 0

    /// Where the notes' "CMUdict only" figure stands among a test list's notes.
    private static let notesCMUdict = 1

    /// Where the notes' "all five" stands in each row of `PipelineConstants.notesCoverage`.
    private static let notesAllFive = 2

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
            families[Self.family(of: source), default: []].append(source)
        }
        for source in sources {
            guard let members = families[Self.family(of: source)], members.count > 1,
                members.first == source
            else {
                continue
            }
            let union = members.reduce(into: Set<String>()) { $0.formUnion(bySource[$1] ?? []) }
            built.append((title: Self.familyTitle(of: source), spellings: union))
        }
        let all = Set(entries.map { $0.entry.spelling.lowercased() })
        built.append((title: Self.allTitle, spellings: all))
        columns = built
    }

    /// The family of a source (P-SRC).
    ///
    /// - Parameter source: The source.
    /// - Returns: Its family; a source P-SRC lacks is a family of its own.
    private static func family(of source: SourceCode) -> String {
        PipelineConstants.sourceProfiles[source]?.family ?? source.rawValue
    }

    /// The title of the column for a source's whole family.
    ///
    /// - Parameter source: A source of the family.
    /// - Returns: The title.
    private static func familyTitle(of source: SourceCode) -> String {
        "\(family(of: source)) family"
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
    /// A list's size is written in plain digits, the same whatever the Mac's region (R1-49).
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
            let cells = [list.title, String(items.count)] + shares + notes
            lines.append("| " + cells.joined(separator: " | ") + " |")
        }
        return lines
    }

    /// The figure a column of the table gives a list, as the table writes it.
    ///
    /// - Parameters:
    ///   - list: The test list.
    ///   - title: The column's title.
    /// - Returns: The figure, or nil when the table has no such column.
    private func figure(of list: TestList, column title: String) -> String? {
        columns.first { $0.title == title }.map { column in
            Self.format(Self.share(list.items, isPlace: list.isPlace, in: column.spellings))
        }
    }

    /// What the table says against the design notes' figures, written under it: which columns
    /// stand for the notes' two, and each cell that differs, with what explains it (REQ-OUT-3,
    /// D-116, D-136, R1-53).
    ///
    /// The notes' "Misaki only" is the column of Misaki's family, and their "CMUdict only" the
    /// column of CMUdict alone. Where CMUdict's cell differs and the family's figure is the
    /// notes', the line says so: the top 100,000 words are the one such row on the pinned
    /// sources, 66.5 against 66.8.
    ///
    /// - Parameter lists: The test lists.
    /// - Returns: The lines; a list that is missing is left out.
    internal func notesComparison(_ lists: [TestList]) -> [String] {
        let misaki = Self.familyTitle(of: PipelineConstants.misakiGold)
        let cmudict = PipelineConstants.cmudict.rawValue
        let family = Self.familyTitle(of: PipelineConstants.cmudict)
        var differences: [String] = []
        for list in lists where !list.items.isEmpty && list.notes.count > Self.notesCMUdict {
            let notes = list.notes
            if let here = figure(of: list, column: misaki), here != notes[Self.notesMisaki] {
                differences.append(
                    "- \(list.title), Misaki only: \(here) here, \(notes[Self.notesMisaki]) in "
                        + "the notes.")
            }
            if let here = figure(of: list, column: cmudict), here != notes[Self.notesCMUdict] {
                var line =
                    "- \(list.title), CMUdict only: \(here) here, \(notes[Self.notesCMUdict]) in "
                    + "the notes."
                if let together = figure(of: list, column: family) {
                    line +=
                        together == notes[Self.notesCMUdict]
                        ? " \(together) is this table's figure for the `\(family)`, every source "
                            + "of the family together, so the notes' figure for this row is the "
                            + "family's."
                        : " The `\(family)` column, every source of the family together, gives "
                            + "\(together)."
                }
                differences.append(line)
            }
        }
        var stands: [String] = []
        if columns.contains(where: { $0.title == misaki }) {
            stands.append("their \"Misaki only\" is the `\(misaki)` column here")
        }
        if columns.contains(where: { $0.title == cmudict }) {
            stands.append("their \"CMUdict only\" is the `\(cmudict)` column here")
        }
        guard !stands.isEmpty else {
            return [
                "The design notes' figures (D-116) have nothing to stand against here: this "
                    + "build has neither Misaki's two dictionaries nor CMUdict."
            ]
        }
        return [
            "Against the design notes' figures (D-116, D-136): "
                + stands.joined(separator: ", and ") + ". "
                + (differences.isEmpty ? "Every such cell matches." : "Cells that differ:"),
            "",
        ] + differences + (differences.isEmpty ? [] : [""]) + allFiveComparison(lists)
    }

    /// How the `all` column stands against the notes' "all five" (REQ-OUT-3).
    ///
    /// With Wiktionary built, the column holds the same five dictionaries as the notes, so each
    /// row's difference is given and explained: the notes' Wiktionary was WikiPron's US table,
    /// and this one is kaikki.org's dump read by D-139 to D-148's rules.
    ///
    /// - Parameter lists: The test lists.
    /// - Returns: The lines.
    private func allFiveComparison(_ lists: [TestList]) -> [String] {
        guard columns.contains(where: { $0.title == PipelineConstants.wiktionary.rawValue }) else {
            return [
                "The `\(Self.allTitle)` column is not the notes' \"all five\": the notes also "
                    + "counted WikiPron's spellings, and WikiPron is not a source (REQ-SRC-3)."
            ]
        }
        var lines = [
            "The `\(Self.allTitle)` column holds the notes' five dictionaries, Misaki gold and "
                + "silver, Wiktionary, AmEPD, and CMUdict, so it stands against their \"all five\" "
                + "(REQ-OUT-3). The figures differ because the notes' Wiktionary was WikiPron's "
                + "US table, made from an older dump, while this one is kaikki.org's dump of "
                + "October 1, 2026 read by this importer's rules (D-139 to D-148): it takes "
                + "untagged pronunciations where none is tagged US (A-7), refuses British and "
                + "qualified ones (D-140, D-141), and skips affixes (D-142). A row can also fall a "
                + "little below one source's figure: Wiktionary spells some names with their "
                + "accents (Ávila, Asunción, Björk), the entry then shows that spelling "
                + "(REQ-MRG-8), and a spelling counts only when an entry has it in small letters. "
                + "By row:",
            "",
        ]
        for list in lists where !list.items.isEmpty && list.notes.count > Self.notesAllFive {
            if let here = figure(of: list, column: Self.allTitle) {
                lines.append(
                    "- \(list.title): \(here) here, \(list.notes[Self.notesAllFive]) in the notes.")
            }
        }
        return lines
    }
}
