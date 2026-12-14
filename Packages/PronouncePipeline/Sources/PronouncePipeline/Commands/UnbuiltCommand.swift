import ArgumentParser

/// A command of `05` §1 whose milestone has not been built yet: it says so and fails.
internal protocol UnbuiltCommand: ParsableCommand {
    /// The milestone of `PLAN.md` that builds it.
    static var milestone: String { get }
}

/// The run every unbuilt command shares.
extension UnbuiltCommand {
    /// Says the command is not built yet.
    ///
    /// - Throws: `PipelineError.notBuilt`, always.
    internal func run() throws {
        throw PipelineError.notBuilt(
            command: Self.configuration.commandName ?? "", milestone: Self.milestone)
    }
}
