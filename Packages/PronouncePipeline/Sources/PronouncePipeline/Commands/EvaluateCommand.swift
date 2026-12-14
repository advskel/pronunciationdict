import ArgumentParser

/// `evaluate`: scores answers against the test set (`08` §3).
///
/// Not built yet (M18).
internal struct EvaluateCommand: UnbuiltCommand {
    /// The command's name and summary.
    internal static let configuration = CommandConfiguration(
        commandName: "evaluate",
        abstract: "Score answers against the test set (not built yet)"
    )

    /// The milestone that builds it.
    internal static let milestone = "M18"
}
