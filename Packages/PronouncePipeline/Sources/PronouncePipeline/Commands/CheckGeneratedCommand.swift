import ArgumentParser

/// `check-generated`: checks one chunk of AI answers (`08` §2).
///
/// Not built yet (M20).
internal struct CheckGeneratedCommand: UnbuiltCommand {
    /// The command's name and summary.
    internal static let configuration = CommandConfiguration(
        commandName: "check-generated",
        abstract: "Check one chunk of AI answers (not built yet)"
    )

    /// The milestone that builds it.
    internal static let milestone = "M20"

    /// The chunk to check.
    @Argument(help: "A chunk of AI answers.")
    internal var file: String?
}
