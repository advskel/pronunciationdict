import PronounceKit
import PronounceStore

/// The rows of the dictionary's `source` table, from a manifest (REQ-OUT-4, D-117).
internal enum SourceRows {
    /// Makes the rows of a manifest's sources (D-117).
    ///
    /// Each pronunciation source in the manifest keeps its P-SRC rank; then each list the merge
    /// uses follows, ranked from 12 in manifest order. The report's test lists get none.
    ///
    /// - Parameter manifest: The manifest.
    /// - Returns: The rows.
    internal static func rows(of manifest: Manifest) -> [DictionarySource] {
        var nextListRank = PipelineConstants.firstListRank
        return manifest.sources.compactMap { source in
            let code = SourceCode(rawValue: source.code)
            let rank: Int
            if let profile = PipelineConstants.sourceProfiles[code] {
                rank = profile.rank
            } else if PipelineConstants.mergeLists.contains(source.code) {
                rank = nextListRank
                nextListRank += 1
            } else {
                return nil
            }
            return DictionarySource(
                code: code,
                name: source.name,
                rank: rank,
                license: source.license,
                url: source.url,
                version: source.version,
                credit: source.credit
            )
        }
    }
}
