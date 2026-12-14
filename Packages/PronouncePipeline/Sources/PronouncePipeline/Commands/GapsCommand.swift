import ArgumentParser

/// `gaps`: lists the words the dictionary lacks, for bulk generation (`08` §2).
///
/// Not built yet (M20).
internal struct GapsCommand: UnbuiltCommand {
    /// The command's name and summary.
    internal static let configuration = CommandConfiguration(
        commandName: "gaps",
        abstract: "List the words the dictionary lacks (not built yet)"
    )

    /// The milestone that builds it.
    internal static let milestone = "M20"
}
