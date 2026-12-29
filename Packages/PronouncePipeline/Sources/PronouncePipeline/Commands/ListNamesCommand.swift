import ArgumentParser
import Foundation

/// `list-names`: writes the list that `ask` works through (REQ-GEN-14, D-494, D-495).
internal struct ListNamesCommand: AsyncParsableCommand {
    /// The command's name and help.
    internal static let configuration = CommandConfiguration(
        commandName: "list-names",
        abstract: "List what the last build lacks of a list, in data/work/direct/<list>.tsv.",
        discussion: """
            One name a line, with at most two countries of its bearers (four for a person), in \
            the order to ask: those from outside the West first, then of unknown countries, then \
            the Western and Latin American ones.
            """
    )

    /// The list.
    @Argument(help: "The list: missing-names or known-people.")
    internal var list: String

    /// The repository's folder.
    @Option(help: "The repository's folder.")
    internal var root = "."

    /// Checks the list's name.
    ///
    /// - Throws: `ValidationError` for one that has no maker.
    internal func validate() throws {
        guard DirectList(rawValue: list) != nil else {
            let lists = DirectList.allCases.map(\.rawValue).joined(separator: ", ")
            throw ValidationError("The lists are \(lists).")
        }
    }

    /// Writes the list.
    ///
    /// - Throws: `PipelineError` when a source or the dictionary is missing.
    internal func run() async throws {
        let folder = URL(fileURLWithPath: root)
        let manifest = try Manifest.read(root: folder)
        let (lines, report) =
            DirectList(rawValue: list) == .missingNames
            ? try Self.names(
                root: folder,
                manifest: manifest,
                rows: try await DirectRunner.searchKeys(root: folder))
            : try Self.people(
                root: folder, manifest: manifest, taken: try await TakenNames(root: folder))
        let path = "\(PipelineConstants.directListFolder)/\(list).tsv"
        try SafeFile.write(
            Data(lines.map { $0 + "\n" }.joined().utf8), to: folder.appendingPathComponent(path))
        print("written to \(path): " + report.joined(separator: "\n"))
    }
}
