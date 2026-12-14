import ArgumentParser

/// `build`: imports, merges, and writes the dictionary and the report (`05` §1).
///
/// Not built yet (M7).
internal struct BuildCommand: UnbuiltCommand {
    /// The command's name and summary.
    internal static let configuration = CommandConfiguration(
        commandName: "build",
        abstract: "Build the dictionary and the report (not built yet)"
    )

    /// The milestone that builds it.
    internal static let milestone = "M7"
}
