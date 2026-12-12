/// What a command printed, and how it ended.
internal struct CommandResult: Equatable {
    /// What the command wrote to standard output and standard error.
    internal let output: String

    /// The command's exit status.
    internal let status: Int32
}
