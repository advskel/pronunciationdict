/// The scale of a search key's popularity (P-SRCH-7), which the store checks and the pipeline
/// computes, so that its bounds are written once (REQ-ARCH-6, D-354, R4-15).
public enum PopularityScale {
    /// The range of a key's popularity: its lower bound is also the figure with no data, and its
    /// upper bound the figure of rank 1 (P-SRCH-7).
    public static let range = KitConstants.popularityRange
}
