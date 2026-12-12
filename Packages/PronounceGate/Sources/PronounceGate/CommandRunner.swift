/// Something that runs a command, so that tests can stand in for the real tools.
internal protocol CommandRunner {
    /// Runs a command and waits for it to end.
    ///
    /// - Parameter command: The tool's name and its arguments.
    /// - Returns: What the command printed, and its exit status.
    /// - Throws: An error if the command cannot be started.
    func run(_ command: [String]) throws -> CommandResult
}
