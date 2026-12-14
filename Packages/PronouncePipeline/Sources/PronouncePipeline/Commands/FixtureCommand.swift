import ArgumentParser

/// `fixture`: builds the fixture dictionary from the fixture records (`05` §1).
///
/// Not built yet (M7).
internal struct FixtureCommand: UnbuiltCommand {
    /// The command's name and summary.
    internal static let configuration = CommandConfiguration(
        commandName: "fixture",
        abstract: "Build the fixture dictionary (not built yet)"
    )

    /// The milestone that builds it.
    internal static let milestone = "M7"
}
