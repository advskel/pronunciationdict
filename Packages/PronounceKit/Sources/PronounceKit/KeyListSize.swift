/// How much a key list will hold, by which its memory is taken once (REQ-SRCH-1, P-DEV-6).
public struct KeyListSize: Equatable, Sendable {
    /// The number of keys.
    public let count: Int

    /// The bytes of the keys.
    public let keyBytes: Int

    /// The bytes of the display texts that differ from their key.
    public let displayBytes: Int

    /// Makes a size; nothing by default.
    ///
    /// - Parameters:
    ///   - count: The number of keys.
    ///   - keyBytes: The bytes of the keys.
    ///   - displayBytes: The bytes of the display texts that differ from their key.
    public init(count: Int = 0, keyBytes: Int = 0, displayBytes: Int = 0) {
        self.count = count
        self.keyBytes = keyBytes
        self.displayBytes = displayBytes
    }
}
