/// Text taken from a saved web page, cleaned the same way for both respelling sources (`05` §3).
internal enum SnapshotText {
    /// Every run of white space, the no-break space among them, as one space, trimmed.
    ///
    /// - Parameter text: The text as the page gives it.
    /// - Returns: The text with single spaces.
    internal static func plain(_ text: String) -> String {
        text.split(whereSeparator: \.isWhitespace).joined(separator: " ")
    }
}
