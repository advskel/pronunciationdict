/// Reads a fixture's ranked list: each line a spelling, a tab, and a rank (D-119); blank lines
/// are left out.
internal enum RankedListFile {
    /// How many fields a line has: the spelling and the rank.
    private static let fieldCount = 2

    /// Reads a list.
    ///
    /// - Parameters:
    ///   - text: The file's text.
    ///   - file: The file's path, for errors.
    /// - Returns: The spellings with their ranks, in the file's order.
    /// - Throws: `PipelineError.unreadableFile` for a line that is not a spelling, a tab, and a
    ///   whole rank of 1 or more.
    internal static func read(_ text: String, file: String) throws(PipelineError)
        -> [NameListEntry]
    {
        var entries: [NameListEntry] = []
        // Lines are counted with the blank ones, so an error names the right line (R1-21).
        for (index, line) in text.fileLines.enumerated() where !line.isEmpty {
            let fields = line.split(separator: "\t", omittingEmptySubsequences: false)
            guard fields.count == fieldCount, !fields[0].isEmpty, let rank = Int(fields[1]),
                rank >= 1
            else {
                throw .unreadableFile(
                    file: file, reason: "line \(index + 1) is not a spelling, a tab, and a rank")
            }
            entries.append(NameListEntry(name: String(fields[0]), rank: rank))
        }
        return entries
    }
}
