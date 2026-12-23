import Foundation

/// What the commands `review` and `check-review` do with a list, by its type of line (REQ-REV-2,
/// REQ-REV-3).
extension ReviewLine {
    /// The lines of a waiting chunk that no part answers, after a line naming the next part.
    ///
    /// - Parameters:
    ///   - name: The chunk's name.
    ///   - root: The repository's folder.
    /// - Returns: The lines to print.
    /// - Throws: `PipelineError` when a file cannot be read.
    internal static func unanswered(of name: ReviewChunkName, root: URL) throws(PipelineError)
        -> [String]
    {
        let chunk = ReviewChunk<Self>(name: name, root: root)
        return ["# next part \(chunk.files.nextPartNumber)"] + (try chunk.unanswered())
    }

    /// Lists a list's waiting chunks and writes new ones.
    ///
    /// - Parameters:
    ///   - list: The list.
    ///   - count: How many new chunks to write.
    ///   - lines: How many lines a chunk asks; nil for the list's own number.
    ///   - showsOurs: Whether the lines of `say` show our pronunciation (REQ-REV-7).
    ///   - root: The repository's folder.
    /// - Returns: The lines to print.
    /// - Throws: `PipelineError` when a file is missing or cannot be written.
    internal static func chunks(
        of list: ReviewList, count: Int, lines: Int?, showsOurs: Bool, root: URL
    ) throws(PipelineError) -> [String] {
        var runner = ReviewRunner<Self>(root: root, list: list)
        runner.chunkLines = lines
        runner.showsOurs = showsOurs
        return try runner.run(count: count)
    }

    /// Checks a chunk and saves an accepted one.
    ///
    /// - Parameters:
    ///   - name: The chunk's name.
    ///   - effort: The effort it was answered at.
    ///   - date: The UTC date the log records.
    ///   - root: The repository's folder.
    /// - Returns: The lines to print.
    /// - Throws: `PipelineError` when the chunk is rejected or a file fails.
    internal static func checked(_ name: ReviewChunkName, effort: String, date: String, root: URL)
        throws(PipelineError) -> [String]
    {
        var runner = CheckReviewRunner<Self>(root: root)
        runner.effort = effort
        return try runner.run(name, date: date)
    }
}
