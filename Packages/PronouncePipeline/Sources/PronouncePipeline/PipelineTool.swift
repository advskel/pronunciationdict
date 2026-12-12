/// The entry point of `pronounce-pipeline`, the command-line tool that builds the pronunciation
/// dictionary (`docs/spec/05-pipeline.md`).
///
/// Planned contents of the package: one importer per source in `Importers/`, the merge, the
/// dictionary build, the bulk-generation checks, and the evaluation. Nothing is implemented yet.
///
/// Do not declare a type named `PronouncePipeline`: a type that shares its module's name makes
/// module-qualified references ambiguous.
@main
internal enum PipelineTool {
    /// What the tool prints until its first milestone is built.
    internal static let notice =
        "pronounce-pipeline: nothing is implemented yet. See docs/spec/05-pipeline.md."

    /// Prints the notice.
    internal static func main() {
        print(notice)
    }
}
