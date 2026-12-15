/// Splitting a file's text into its lines.
extension StringProtocol {
    /// The lines, each without its line break, which may be LF or CRLF (R1-21).
    ///
    /// Swift reads CRLF as one character, so splitting at LF alone would leave a CRLF file whole.
    /// Empty lines are kept, so that the place of each line in the list is its line number less
    /// one; text that ends with a line break has an empty last line.
    internal var fileLines: [SubSequence] {
        split(omittingEmptySubsequences: false) { $0 == "\n" || $0 == "\r\n" }
    }
}
