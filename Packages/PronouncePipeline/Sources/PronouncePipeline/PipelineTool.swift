import ArgumentParser

/// The entry point of `pronounce-pipeline`, the command-line tool that builds the pronunciation
/// dictionary (`docs/spec/05-pipeline.md`), with the commands of `05` §1.
///
/// A command that fails prints a plain message and exits with a non-zero status (REQ-PIPE-3).
///
/// Do not declare a type named `PronouncePipeline`: a type that shares its module's name makes
/// module-qualified references ambiguous.
@main
internal struct PipelineTool: AsyncParsableCommand {
    /// The tool's name, summary, and commands (`05` §1).
    internal static let configuration = CommandConfiguration(
        commandName: "pronounce-pipeline",
        abstract:
            "Builds the pronunciation dictionary from its sources (docs/spec/05-pipeline.md).",
        subcommands: [
            FetchCommand.self, ImportCommand.self, BuildCommand.self, FixtureCommand.self,
            ReportCommand.self, CategoriesCommand.self, CheckCategoriesCommand.self,
            ReviewCommand.self, CheckReviewCommand.self, ReviewEvidenceCommand.self,
            AskCommand.self, AskBatchCommand.self, ListNamesCommand.self, GapsCommand.self,
            CheckGeneratedCommand.self,
            EvaluateCommand.self,
            CompareCommand.self,
        ]
    )
}
