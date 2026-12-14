/// Comparing text by its code points.
extension String {
    /// Whether this text comes before another in code-point order, the order the merge breaks
    /// ties and sorts in, the same on every Mac (D-106, D-112, D-114).
    ///
    /// - Parameter other: Another text.
    /// - Returns: True when this text comes first.
    internal func precedesInCodePoints(_ other: String) -> Bool {
        unicodeScalars.map(\.value).lexicographicallyPrecedes(other.unicodeScalars.map(\.value))
    }
}
