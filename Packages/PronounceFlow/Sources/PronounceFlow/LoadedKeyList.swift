import PronounceKit

/// The key list once in memory, with what its load took (REQ-SRCH-1, P-DEV-6, REQ-UI-24).
public struct LoadedKeyList: Sendable {
    /// The matcher over the list.
    public let matcher: KeyMatcher

    /// How long the load took, from its start to the list's being ready.
    public let loadTime: Duration

    /// The memory the list takes, in bytes.
    public let byteCount: Int

    /// Makes a loaded list.
    ///
    /// - Parameters:
    ///   - list: The list.
    ///   - loadTime: How long the load took.
    public init(list: SearchKeyList, loadTime: Duration) {
        matcher = KeyMatcher(list: list)
        self.loadTime = loadTime
        byteCount = list.byteCount
    }
}
