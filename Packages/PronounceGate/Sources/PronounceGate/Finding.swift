/// One breach of a rule, at a place in a source file.
internal struct Finding: Equatable {
    /// The column of the place, counted from 1.
    internal let column: Int

    /// The line of the place, counted from 1.
    internal let line: Int

    /// What is wrong, with the ID of the rule.
    internal let message: String

    /// The file's path, as it was given to the tool.
    internal let path: String

    /// The finding in the form Xcode and editors understand: `path:line:column: error: message`.
    internal var text: String {
        "\(path):\(line):\(column): error: \(message)"
    }
}
