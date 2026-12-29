import PronounceKit

/// How many families of sources give a pronunciation, for the report (REQ-OUT-2, P-SRC).
extension Pronunciation {
    /// The number of families; a source that P-SRC lacks is one of its own.
    internal var familyCount: Int {
        Set(sources.map { PipelineConstants.sourceProfiles[$0]?.family ?? $0.rawValue }).count
    }
}
