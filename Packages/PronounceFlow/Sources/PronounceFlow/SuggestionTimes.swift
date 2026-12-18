/// The figures of the Debug line under the suggestions (REQ-UI-24, P-DEV-3, P-DEV-6, D-240).
public struct SuggestionTimes: Sendable, Hashable {
    /// How long the last suggestion search took, from the end of the pause until the suggestions
    /// were ready.
    public let search: Duration

    /// How long the key list took to load, or nil while it loads.
    public let listLoad: Duration?

    /// The memory the key list takes, in bytes, or nil while it loads.
    public let listBytes: Int?

    /// Makes the figures.
    ///
    /// - Parameters:
    ///   - search: The last search's time.
    ///   - listLoad: The key list's load time.
    ///   - listBytes: The key list's size.
    public init(search: Duration, listLoad: Duration?, listBytes: Int?) {
        self.search = search
        self.listLoad = listLoad
        self.listBytes = listBytes
    }
}
