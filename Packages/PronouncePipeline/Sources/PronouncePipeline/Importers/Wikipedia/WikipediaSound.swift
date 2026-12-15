/// A pronunciation template read for its label and its variants (`05` §3).
internal struct WikipediaSound: Sendable, Hashable {
    /// Whether it is labeled "locally", which gives the label `local` (D-162).
    internal let isLocal: Bool

    /// Its variants, in order (D-161).
    internal let variants: [WikipediaVariant]
}
