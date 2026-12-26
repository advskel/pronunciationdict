import PronounceKit

/// OpenAlex, the public list of the authors of scholarly works (D-496).
extension PipelineConstants {
    /// Its names, counted by country.
    internal static let openAlex = SourceCode(rawValue: "openalex")

    /// Its list of author files.
    internal static let openAlexManifest =
        "https://openalex.s3.amazonaws.com/data/jsonl/authors/manifest.json"

    /// How many of its files are read at once.
    internal static let openAlexFilesAtOnce = 10
}
