import ArgumentParser
import Foundation

/// `fixture`: builds the fixture dictionary from the fixture's records, lists, and manifest in
/// git (`05` §1, D-119, D-123).
internal struct FixtureCommand: ParsableCommand {
    /// The command's name and summary.
    internal static let configuration = CommandConfiguration(
        commandName: "fixture",
        abstract: "Build data/fixtures/dictionary.sqlite from the fixture files beside it."
    )

    /// The repository's folder.
    @Option(help: "The repository's folder.")
    internal var root = "."

    /// Builds and prints what was written.
    ///
    /// - Throws: `PipelineError` when the fixture cannot be built.
    internal func run() throws {
        let folder = URL(fileURLWithPath: root)
            .appendingPathComponent(PipelineConstants.fixturesFolder)
        let output = folder.appendingPathComponent(PipelineConstants.fixtureDictionary)
        let count = try FixtureRunner(folder: folder).build(to: output)
        print(
            "\(PipelineConstants.fixturesFolder)/\(PipelineConstants.fixtureDictionary): "
                + "\(count) entries")
    }
}
