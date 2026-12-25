import Foundation
import PronounceFlow
import PronounceKit

/// Imports the native spellings of given names and family names from Wikidata (`05` §3, D-475):
/// for each name in Latin letters, how its bearers write it, the most common first.
internal enum WikidataImporter {
    /// The answers it reads, each named as its file begins.
    internal enum Answer: String, CaseIterable, Sendable {
        /// The countries of the bearers of names whose spelling names no language.
        case countries = "countries"

        /// The languages that the names' items name.
        case languages = "languages"

        /// The names' English labels, with how many people bear each.
        case namesEnglish = "names-en"

        /// The names' labels for every language, with how many people bear each.
        case namesMultilingual = "names-mul"

        /// The names' native spellings.
        case native = "native"

        /// How many cells each of its rows has.
        internal var columns: Int {
            self == .languages ? WikidataTable.twoColumns : WikidataTable.threeColumns
        }
    }

    /// One native spelling of a name while its bearers are counted.
    private struct Spelling {
        /// The spelling, with the traditional form that most bearers have.
        var written: NativeSpelling

        /// How many people bear it.
        var count = 0

        /// How many people bear the traditional form.
        var traditionalCount = 0
    }

    /// What is counted of the names, by search key.
    private struct Counts {
        /// The native spellings, by language.
        var spellings: [String: [LanguageTag: [ExactText: Spelling]]] = [:]

        /// How many people bear each spelling in Latin letters.
        var bearers: [String: [ExactText: Int]] = [:]

        /// Counts an item's names.
        ///
        /// - Parameters:
        ///   - named: The item's names in Latin letters.
        ///   - found: Its native spellings.
        mutating func add(_ named: [Bearers], found: [LanguageTag: [NativeSpelling]]) {
            let count = named.map(\.count).max() ?? 0
            for key in Set(named.map { SpellingKeys.searchKey($0.name) }) where !key.isEmpty {
                for (language, written) in found {
                    WikidataImporter.add(
                        written,
                        count: count,
                        to: &spellings[key, default: [:]][language, default: [:]]
                    )
                }
            }
            for name in named {
                bearers[SpellingKeys.searchKey(name.name), default: [:]][
                    ExactText(name.name), default: 0] += name.count
            }
        }
    }

    /// A name's label and how many people bear it.
    internal struct Bearers {
        /// The label, in Latin letters.
        internal let name: String

        /// The people.
        internal let count: Int
    }

    /// What marks a reading that Japanese spells out in kana beside the name itself.
    private static let kanaTags: Set<String> = ["ja-hira", "ja-kana", "ja-hrkt"]

    /// The names in Latin letters that people bear, by item, with both of Wikidata's labels where
    /// they differ.
    ///
    /// - Parameter tables: The two answers of labels.
    /// - Returns: Each item's names, in the tables' order.
    internal static func names(in tables: [WikidataTable]) -> [Substring: [Bearers]] {
        var names: [Substring: [Bearers]] = [:]
        for row in tables.flatMap(\.rows) {
            guard let item = WikidataTable.item(row[0]), let count = Int(row[WikidataTable.third])
            else {
                continue
            }
            let name = WikidataTable.bare(WikidataTable.label(row[1]).text)
            guard WritingScript.isWritten(name, in: [WritingScript.latin]),
                names[item]?.contains(where: { $0.name == name }) != true
            else {
                continue
            }
            names[item, default: []].append(Bearers(name: name, count: count))
        }
        return names
    }

    /// Reads the answers.
    ///
    /// - Parameters:
    ///   - root: The repository's folder.
    ///   - manifest: The manifest.
    /// - Returns: The records, as native names, and the spellings left out.
    /// - Throws: `PipelineError` when an answer is missing, unreadable, or not the manifest's.
    internal static func importAnswers(root: URL, manifest: Manifest) throws(PipelineError)
        -> ImportResult
    {
        let table = { (answer: Answer) throws(PipelineError) in
            try Self.table(answer, root: root, manifest: manifest)
        }
        return records(
            names: try bearers(root: root, manifest: manifest),
            native: try table(.native),
            languages: WikidataLanguage(
                named: try table(.languages), countries: try table(.countries))
        )
    }

    /// The names that people bear, by item, for `gaps` too (REQ-GEN-1, D-470).
    ///
    /// - Parameters:
    ///   - root: The repository's folder.
    ///   - manifest: The manifest.
    /// - Returns: Each item's names in Latin letters.
    /// - Throws: `PipelineError` when an answer is missing, unreadable, or not the manifest's.
    internal static func bearers(root: URL, manifest: Manifest) throws(PipelineError)
        -> [Substring: [Bearers]]
    {
        names(in: [
            try table(.namesEnglish, root: root, manifest: manifest),
            try table(.namesMultilingual, root: root, manifest: manifest),
        ])
    }

    /// Reads one of the answers.
    ///
    /// - Parameters:
    ///   - answer: The answer.
    ///   - root: The repository's folder.
    ///   - manifest: The manifest.
    /// - Returns: Its rows.
    /// - Throws: `PipelineError` when it is missing, unreadable, or not the manifest's.
    private static func table(_ answer: Answer, root: URL, manifest: Manifest)
        throws(PipelineError) -> WikidataTable
    {
        let file = try RawFile.read(
            PipelineConstants.wikidata.rawValue,
            beginning: answer.rawValue,
            root: root,
            manifest: manifest
        )
        return try WikidataTable(file.bytes, file: file.path, columns: answer.columns)
    }

    /// Makes the records.
    ///
    /// - Parameters:
    ///   - names: The names in Latin letters, by item.
    ///   - native: The native spellings: an item, a spelling, and its tag in each row.
    ///   - languages: What says which language a spelling is in.
    /// - Returns: The records, one for each search key, and the spellings left out.
    internal static func records(
        names: [Substring: [Bearers]], native: WikidataTable, languages: WikidataLanguage
    ) -> ImportResult {
        var rejects: [RejectedRow] = []
        var labels: [Substring: [WikidataTable.Label]] = [:]
        for row in native.rows {
            guard let item = WikidataTable.item(row[0]), names[item] != nil else {
                continue
            }
            let label = WikidataTable.label(row[1])
            // A spelling in Latin letters is the name itself.
            if !WritingScript.hasLatin(label.text) {
                labels[item, default: []].append(label)
            }
        }
        var counts = Counts()
        for (item, spellings) in labels {
            counts.add(
                names[item] ?? [],
                found: usable(spellings, item: item, languages: languages, rejects: &rejects))
        }
        var records: [Record] = []
        for (key, forms) in counts.spellings.sorted(by: { $0.key < $1.key }) {
            guard let spelling = mostBorne(counts.bearers[key] ?? [:]) else {
                continue
            }
            do {
                records.append(
                    try Record(
                        spelling: spelling, kind: .name, pronunciations: Self.forms(of: forms)))
            } catch {
                rejects.append(
                    RejectedRow(location: key, reason: .record(error), text: spelling))
            }
        }
        rejects.sort { ($0.location, $0.text) < ($1.location, $1.text) }
        return ImportResult(
            rowsRead: native.rows.count,
            records: [],
            rejects: rejects,
            nullsSkipped: 0,
            flapsWithoutT: [],
            nativeNames: records
        )
    }

    /// An item's spellings that can be used, each with its language, once for each language and
    /// spelling.
    ///
    /// - Parameters:
    ///   - labels: The item's spellings in other scripts.
    ///   - item: The item.
    ///   - languages: What says which language a spelling is in.
    ///   - rejects: The spellings left out, which it adds to.
    /// - Returns: The spellings by language.
    private static func usable(
        _ labels: [WikidataTable.Label],
        item: Substring,
        languages: WikidataLanguage,
        rejects: inout [RejectedRow]
    ) -> [LanguageTag: [NativeSpelling]] {
        var found: [LanguageTag: [NativeSpelling]] = [:]
        // The kana of a name that is also written in characters is its reading.
        let hasCharacters = labels.contains { WritingScript.isWritten($0.text, in: ["Hani"]) }
        for label in labels where !(hasCharacters && kanaTags.contains(label.tag)) {
            let reject = { (reason: RejectReason) in
                RejectedRow(location: String(item), reason: reason, text: label.text)
            }
            let text = WikidataTable.bare(label.text)
            guard let language = languages.language(of: label, item: item) else {
                rejects.append(reject(.unknownLanguage))
                continue
            }
            guard !WiktionaryTags.notLiving.contains(language.languageSubtag) else {
                continue
            }
            guard LanguageNames.knownName(of: language) != nil else {
                rejects.append(reject(.unnamedLanguage(language.code)))
                continue
            }
            guard WritingScript.isWritten(text, in: WritingScript.scripts(of: language)) else {
                rejects.append(reject(.otherScript(language.code)))
                continue
            }
            let written = NativeSpelling.simplified(text, language: language)
            if let index = found[language]?.firstIndex(where: { $0.text == written.text }) {
                if written.traditional != nil {
                    found[language]?[index] = written
                }
            } else {
                found[language, default: []].append(written)
            }
        }
        return found
    }

    /// Counts an item's bearers for its spellings of one language.
    ///
    /// - Parameters:
    ///   - spellings: The item's spellings.
    ///   - count: Its bearers.
    ///   - counts: The name's spellings, which it changes.
    private static func add(
        _ spellings: [NativeSpelling], count: Int, to counts: inout [ExactText: Spelling]
    ) {
        for written in spellings {
            var spelling = counts[ExactText(written.text)] ?? Spelling(written: written)
            spelling.count += count
            if let traditional = written.traditional,
                count > spelling.traditionalCount
                    || (count == spelling.traditionalCount
                        && traditional < spelling.written.traditional ?? "")
            {
                spelling.written = written
                spelling.traditionalCount = count
            }
            counts[ExactText(written.text)] = spelling
        }
    }

    /// A name's forms: the languages with the most bearers first, and in each the spellings that
    /// enough of them have (P-ENT-8, D-474).
    ///
    /// - Parameter languages: The counted spellings of each language.
    /// - Returns: The forms.
    private static func forms(of languages: [LanguageTag: [ExactText: Spelling]])
        -> [RecordPronunciation]
    {
        let totals = languages.map { language, spellings in
            (
                language: language, spellings: Array(spellings.values),
                total: spellings.values.reduce(0) { $0 + $1.count }
            )
        }
        .sorted { ($1.total, $0.language.code) < ($0.total, $1.language.code) }
        return totals.flatMap { language, spellings, total in
            spellings.sorted { first, second in
                first.count != second.count
                    ? first.count > second.count
                    : first.written.text.precedesInCodePoints(second.written.text)
            }
            .filter { Double($0.count) >= Double(total) * PipelineConstants.fewestBearersShare }
            .prefix(PipelineConstants.spellingsOfLanguage)
            .map { spelling in
                RecordPronunciation(
                    ipa: "", language: language, label: .original, written: spelling.written)
            }
        }
    }

    /// The spelling in Latin letters that most bearers have.
    ///
    /// - Parameter bearers: The bearers of each spelling.
    /// - Returns: The spelling, of several the first in code-point order.
    internal static func mostBorne(_ bearers: [ExactText: Int]) -> String? {
        bearers.min { first, second in
            first.value != second.value
                ? first.value > second.value
                : first.key.text.precedesInCodePoints(second.key.text)
        }?
        .key.text
    }
}
