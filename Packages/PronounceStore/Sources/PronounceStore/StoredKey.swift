/// A key as SQLite stores and compares it: by its UTF-8 bytes, not by Swift's comparison of text,
/// which takes composed and decomposed letters for the same (REQ-DB-4, REQ-DB-5, R1-11).
internal struct StoredKey: Hashable, Comparable {
    /// The key's text.
    internal let text: String

    /// Its UTF-8 bytes, which decide equality and order.
    private let bytes: [UInt8]

    /// Makes a stored key.
    ///
    /// - Parameter text: The key.
    internal init(_ text: String) {
        self.text = text
        bytes = Array(text.utf8)
    }

    /// Whether two keys have the same bytes.
    ///
    /// - Parameters:
    ///   - lhs: One key.
    ///   - rhs: Another key.
    /// - Returns: True when their bytes are the same.
    internal static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.bytes == rhs.bytes
    }

    /// Orders keys by their bytes, as SQLite's BINARY collation does.
    ///
    /// - Parameters:
    ///   - lhs: One key.
    ///   - rhs: Another key.
    /// - Returns: True when `lhs` comes first.
    internal static func < (lhs: Self, rhs: Self) -> Bool {
        lhs.bytes.lexicographicallyPrecedes(rhs.bytes)
    }

    /// Hashes the key's bytes.
    ///
    /// - Parameter hasher: The hasher.
    internal func hash(into hasher: inout Hasher) {
        hasher.combine(bytes)
    }
}
