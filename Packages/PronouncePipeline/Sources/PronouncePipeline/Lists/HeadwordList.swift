import Foundation
import PronounceKit

/// The headwords of Wiktionary that the dictionary lacks, from the file `compare` writes beside
/// the private references, outside the repository (REQ-GEN-1, D-446).
///
/// Its lines are in the order to ask already: the group of each says only why it stands there.
internal struct HeadwordList: Sendable {
    /// No headwords, for a run without the file.
    internal static let empty = Self(lines: [], names: [])

    /// The columns of the file.
    private static let header = ["spelling", "kind", "group"]

    /// Why a headword is asked, in the order of the groups (D-446): the word frequency list has it,
    /// both references have it, or only the first or the second has.
    private static let groups = ["frequency", "both", "first", "second"]

    /// The lines to ask, in the file's order.
    internal let lines: [GapLine]

    /// The lines that are `name` lines; the others are `word` lines.
    internal let names: Set<GapLine>

    /// Makes a list.
    ///
    /// - Parameters:
    ///   - lines: The lines.
    ///   - names: Those that are `name` lines.
    private init(lines: [GapLine], names: Set<GapLine>) {
        self.lines = lines
        self.names = names
    }

    /// Reads the file.
    ///
    /// - Parameter url: The file.
    /// - Throws: `PipelineError.missingInput` when there is no such file, or
    ///   `PipelineError.unreadableFile` when it is not UTF-8 or not in its format.
    internal init(url: URL) throws(PipelineError) {
        guard let data = FileManager.default.contents(atPath: url.path) else {
            throw .missingInput(url.path)
        }
        guard let text = String(data: data, encoding: .utf8) else {
            throw .unreadableFile(file: url.path, reason: "not UTF-8")
        }
        try self.init(text: text, file: url.path)
    }

    /// Reads the file's text.
    ///
    /// - Parameters:
    ///   - text: Tab-separated text with the header `spelling`, `kind`, `group`.
    ///   - file: The file's path, for errors.
    /// - Throws: `PipelineError.unreadableFile` without the header, or for a line that is not a
    ///   spelling, `word` or `name`, and a group.
    internal init(text: String, file: String) throws(PipelineError) {
        let rows = text.fileLines.map { line in
            line.split(separator: "\t", omittingEmptySubsequences: false).map(String.init)
        }
        guard rows.first == Self.header else {
            throw .unreadableFile(
                file: file, reason: "the header is not \(Self.header.joined(separator: ", "))")
        }
        var read: [GapLine] = []
        var named: Set<GapLine> = []
        for (index, cells) in rows.enumerated().dropFirst() where cells != [""] {
            guard cells.count == Self.header.count, !SpellingKeys.searchKey(cells[0]).isEmpty,
                // A line of a chunk would read what follows this as a context.
                !cells[0].contains(PipelineConstants.lineSeparator),
                let kind = EntryKind(code: cells[1]), [.word, .name].contains(kind),
                cells.last.map(Self.groups.contains) == true
            else {
                throw .unreadableFile(
                    file: file,
                    reason: "line \(index + 1) is not a spelling, word or name, and a group")
            }
            let line = GapLine(spelling: cells[0])
            read.append(line)
            if kind == .name {
                named.insert(line)
            }
        }
        self.init(lines: read, names: named)
    }

    /// How many of a chunk's canaries are names, so that they are hidden among its lines: the
    /// share of its lines that are, rounded (REQ-GEN-2, D-446).
    ///
    /// - Parameter lines: The chunk's lines.
    /// - Returns: The number, from 0 to P-GEN-3; 0 for no lines.
    internal func nameCanaries(among lines: [GapLine]) -> Int {
        guard !lines.isEmpty else {
            return 0
        }
        let share = Double(lines.count(where: names.contains)) / Double(lines.count)
        return Int((share * Double(PipelineConstants.canariesPerChunk)).rounded())
    }
}
