import ArgumentParser
import Foundation

/// `report`: prints the report of the last build (`05` §1, REQ-OUT-2).
internal struct ReportCommand: ParsableCommand {
    /// The command's name and summary.
    internal static let configuration = CommandConfiguration(
        commandName: "report",
        abstract: "Print the report of the last build (data/out/report.md)."
    )

    /// The repository's folder.
    @Option(help: "The repository's folder.")
    internal var root = "."

    /// The report's text.
    ///
    /// - Parameter root: The repository's folder.
    /// - Returns: The text.
    /// - Throws: `PipelineError.noReport` when no build has written one.
    internal static func text(root: URL) throws(PipelineError) -> String {
        let url = root.appendingPathComponent(PipelineConstants.reportPath)
        guard let data = FileManager.default.contents(atPath: url.path),
            let text = String(data: data, encoding: .utf8)
        else {
            throw .noReport
        }
        return text
    }

    /// Prints the report.
    ///
    /// - Throws: `PipelineError.noReport` when there is none.
    internal func run() throws {
        print(try Self.text(root: URL(fileURLWithPath: root)), terminator: "")
    }
}
