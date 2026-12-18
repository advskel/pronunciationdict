/// What a corrected result says above its cards: "Showing results for *shown*. Search instead
/// for *typed*." (REQ-UI-15, REQ-FLOW-6, D-249).
public struct SearchCorrection: Sendable, Hashable {
    /// The text the result is for: a correction's display text, or the query with its corrected
    /// words' display texts (D-249).
    public let shown: String

    /// The query as typed, which "Search instead" looks up without correcting.
    public let typed: String

    /// Makes a correction line.
    ///
    /// - Parameters:
    ///   - shown: The text the result is for.
    ///   - typed: The query as typed.
    public init(shown: String, typed: String) {
        self.shown = shown
        self.typed = typed
    }
}
