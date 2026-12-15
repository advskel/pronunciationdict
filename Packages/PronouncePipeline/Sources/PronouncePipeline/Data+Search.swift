import Foundation

/// Finding bytes in bytes, fast enough for every line of a large file.
extension Data {
    /// Whether some bytes occur in these bytes, found with the C library's `memmem`, which is
    /// fast enough to test every line of a file of gigabytes (D-139).
    ///
    /// - Parameter needle: The bytes to find.
    /// - Returns: True when they occur.
    internal func containsBytes(_ needle: [UInt8]) -> Bool {
        firstOffset(of: needle, from: 0) != nil
    }

    /// Where some bytes first occur, counted from the start of these bytes.
    ///
    /// - Parameters:
    ///   - needle: The bytes to find.
    ///   - start: Where to start looking.
    /// - Returns: Their offset, or nil when they do not occur.
    internal func firstOffset(of needle: [UInt8], from start: Int) -> Int? {
        guard start < count else {
            return nil
        }
        return withUnsafeBytes { haystack -> Int? in
            needle.withUnsafeBytes { wanted -> Int? in
                guard let base = haystack.baseAddress else {
                    return nil
                }
                let found = memmem(
                    base + start, haystack.count - start, wanted.baseAddress, wanted.count)
                return found.map { base.distance(to: UnsafeRawPointer($0)) }
            }
        }
    }
}
