import ArgumentParser

/// `report`: prints the report of the last build (`05` §1).
///
/// Not built yet (M7).
internal struct ReportCommand: UnbuiltCommand {
    /// The command's name and summary.
    internal static let configuration = CommandConfiguration(
        commandName: "report",
        abstract: "Print the report of the last build (not built yet)"
    )

    /// The milestone that builds it.
    internal static let milestone = "M7"
}
