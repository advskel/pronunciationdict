/// One private reference, read (REQ-EVAL-7).
internal struct ReferenceFile: Sendable {
    /// Its rows, those of affixes left out.
    internal let rows: [ReferenceRow]

    /// Its lines as they are in the file, without the comments and the empty lines.
    internal let lines: Set<String>

    /// Reads a reference.
    ///
    /// - Parameters:
    ///   - text: The file's text.
    ///   - table: Its table.
    internal init(text: String, table: ReferenceTable) {
        rows = ReferenceReader(table: table).rows(of: text)
        lines = Set(
            text.fileLines.filter { line in
                line.contains("\t") && !line.hasPrefix(PipelineConstants.referenceCommentMark)
            }
            .map(String.init))
    }
}
