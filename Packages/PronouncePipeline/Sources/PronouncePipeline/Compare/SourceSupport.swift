import PronounceKit

/// How well the dictionary's sources support a sound (REQ-EVAL-7).
internal enum SourceSupport: Hashable, Sendable {
    /// Only the AI answers give it.
    case generatedOnly

    /// One source family gives it: which.
    case oneFamily(String)

    /// Two or more source families agree on it.
    case severalFamilies

    /// Counts the families of a pronunciation's sources, as the merge does (P-CONF-2).
    ///
    /// - Parameter sources: The sources.
    internal init(sources: [SourceCode]) {
        let families = Set(
            sources.map { source in
                PipelineConstants.sourceProfiles[source]?.family ?? source.rawValue
            })
        if families.count > 1 {
            self = .severalFamilies
        } else if sources.allSatisfy({ $0 == PipelineConstants.generated }) {
            self = .generatedOnly
        } else {
            self = .oneFamily(families.first ?? "")
        }
    }
}
