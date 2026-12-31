import Foundation
import PronounceKit

/// The words whose main sounds are set by hand: those that Americans say in two or more ways about
/// as often, and those whose usual sound no rule finds (REQ-MRG-18, D-541).
///
/// It is `data/main-sounds.tsv`, in git, with a header and one row for each entry. The reader is
/// strict: a row that is not as the format says, or that fits no entry, fails the build.
internal struct MainSounds: Sendable {
    /// One row.
    private struct Row: Sendable {
        /// Its line in the file, from 1.
        let line: Int

        /// The spelling of the entry, which has no context.
        let spelling: ExactText

        /// The kind of the entry.
        let kind: EntryKind

        /// The main sounds, the most common first.
        let sounds: [String]

        /// Those of them that no source gives the entry.
        let added: Set<String>

        /// Those whose source's note the surveys contradict.
        let withoutNote: Set<String>
    }

    /// A table with no rows.
    internal static let empty = Self(file: PipelineConstants.mainSoundsPath, rows: [])

    /// The file's path, for messages.
    private let file: String

    /// The rows, in the file's order.
    private let rows: [Row]

    /// Reads the table of a repository.
    ///
    /// - Parameter root: The repository's folder.
    /// - Returns: The table.
    /// - Throws: `PipelineError.missingInput` when the file is missing or not UTF-8, and
    ///   `.invalidRecord` for a row that is not as the format says.
    internal static func read(root: URL) throws(PipelineError) -> Self {
        let path = PipelineConstants.mainSoundsPath
        guard
            let data = FileManager.default.contents(atPath: root.appendingPathComponent(path).path),
            let text = String(data: data, encoding: .utf8)
        else {
            throw .missingInput(path)
        }
        return try read(text, file: path)
    }

    /// Reads a table from its text.
    ///
    /// - Parameters:
    ///   - text: The file's text: the header, then one row on each line.
    ///   - file: The file's path, for messages.
    /// - Returns: The table.
    /// - Throws: `PipelineError.invalidRecord` with the line and what is wrong with it.
    internal static func read(_ text: String, file: String) throws(PipelineError) -> Self {
        let columns = PipelineConstants.mainSoundsColumns
        let table = text.split(separator: "\n").map { line in
            line.split(separator: "\t", omittingEmptySubsequences: false).map(String.init)
        }
        guard table.first == columns else {
            throw .invalidRecord(file: file, line: 1, reason: "the header is not \(columns)")
        }
        var read: [Row] = []
        for (index, fields) in table.enumerated().dropFirst() {
            guard fields.count == columns.count, let kind = EntryKind(code: fields[1]) else {
                throw .invalidRecord(
                    file: file, line: index + 1, reason: "the row is not \(columns)")
            }
            // The three lists of sounds stand after the spelling and the kind.
            var lists = fields.dropFirst().dropFirst().map(Self.listed(in:))[...]
            let main = lists.popFirst() ?? []
            let row = Row(
                line: index + 1,
                spelling: ExactText(fields[0]),
                kind: kind,
                sounds: main,
                added: Set(lists.popFirst() ?? []),
                withoutNote: Set(lists.popFirst() ?? [])
            )
            guard !main.isEmpty, Set(main).count == main.count,
                row.added.union(row.withoutNote).isSubset(of: main),
                row.added.count < main.count
            else {
                throw .invalidRecord(
                    file: file, line: row.line, reason: "its sounds do not fit each other")
            }
            do {
                // Here and not only in the merge, which comes twenty minutes into a build.
                for sound in main {
                    _ = try added(sound)
                }
            } catch {
                throw .invalidRecord(file: file, line: row.line, reason: "\(error)")
            }
            read.append(row)
        }
        return Self(file: file, rows: read)
    }

    /// The sounds that a field lists.
    ///
    /// - Parameter field: The field.
    /// - Returns: The sounds.
    private static func listed(in field: String) -> [String] {
        field.isEmpty
            ? [] : field.components(separatedBy: PipelineConstants.mainSoundsSeparator)
    }

    /// Whether an entry is the one that a row names: it has every sound of the row but those that
    /// the row adds, so that the noun *envelope* is, and the verb is not.
    ///
    /// - Parameters:
    ///   - entry: The entry.
    ///   - row: The row.
    /// - Returns: True when it is.
    private static func isNamed(_ entry: Entry, by row: Row) -> Bool {
        let own = Set(entry.pronunciations.filter(\.language.isAmericanEnglish).map(\.ipa))
        return entry.kind == row.kind && entry.context.isEmpty
            && ExactText(entry.spelling) == row.spelling
            && own.isSuperset(of: Set(row.sounds).subtracting(row.added))
    }

    /// A sound that no source gives, as the override list's.
    ///
    /// - Parameter ipa: The sound.
    /// - Returns: The pronunciation.
    /// - Throws: `EntryError` when it is not in its stored form.
    private static func added(_ ipa: String) throws(EntryError) -> Pronunciation {
        try Pronunciation(
            ipa: ipa,
            language: .americanEnglish,
            label: .common,
            sources: [PipelineConstants.override],
            confidence: PipelineConstants.addedSoundConfidence
        )
    }

    /// An entry with a row's sounds first, each called common.
    ///
    /// - Parameters:
    ///   - entry: The entry.
    ///   - row: The row.
    /// - Returns: The entry; its other sounds follow, none of them common.
    /// - Throws: `EntryError` when a sound breaks a rule.
    private static func entry(_ entry: Entry, by row: Row) throws(EntryError) -> Entry {
        var main: [Pronunciation] = []
        for sound in row.sounds {
            if let own = entry.pronunciations.first(where: { $0.ipa == sound }) {
                main.append(own)
            } else {
                main.append(try added(sound))
            }
        }
        var all: [Pronunciation] = []
        for own in entry.pronunciations {
            let isKept = !row.withoutNote.contains(own.ipa)
            all.append(try own.with(label: own.label, note: isKept ? own.note : nil))
        }
        return try MainSoundForms.leading(try entry.with(pronunciations: all), with: main)
    }

    /// Sets the main sounds of the entries that the table names, and of their forms and of the
    /// phrases with them (`MainSoundForms`).
    ///
    /// It comes after the review, whose answers know an entry by its sounds and their order.
    ///
    /// - Parameter entries: The entries.
    /// - Returns: The same entries, in the same order.
    /// - Throws: `PipelineError.invalidRecord` for a row that does not name exactly one entry, or
    ///   whose sound breaks a rule.
    internal func apply(to entries: [Entry]) throws(PipelineError) -> [Entry] {
        var entries = entries
        var words: [String: [Pronunciation]] = [:]
        let spellings = Set(rows.map(\.spelling))
        let places = entries.indices.filter { spellings.contains(ExactText(entries[$0].spelling)) }
        for row in rows {
            let named = places.filter { Self.isNamed(entries[$0], by: row) }
            guard let place = named.first, named.count == 1 else {
                throw .invalidRecord(
                    file: file, line: row.line, reason: "\(named.count) entries have its sounds")
            }
            do {
                entries[place] = try Self.entry(entries[place], by: row)
            } catch {
                throw .invalidRecord(file: file, line: row.line, reason: "\(error)")
            }
            words[row.spelling.text] = Array(
                entries[place].pronunciations.prefix(row.sounds.count))
        }
        let forms = MainSoundForms(words: words)
        return words.isEmpty ? entries : entries.map(forms.apply(to:))
    }
}
