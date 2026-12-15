/// Text that is equal to other text only when it has the same Unicode scalars (R1-47).
///
/// Swift's `==` calls canonically equivalent text equal, so a composed é equals a decomposed
/// one. The merge compares a context as exact text (REQ-MRG-1, D-114) and orders text by code
/// point (REQ-IDX-3), so its keys and sets hold this type, and what it keeps never depends on
/// which of two such texts arrived first (REQ-PIPE-2).
internal struct ExactText: Sendable, Hashable {
    /// The text.
    internal let text: String

    /// Wraps text.
    ///
    /// - Parameter text: The text.
    internal init(_ text: String) {
        self.text = text
    }

    /// Whether two texts have the same scalars in the same order.
    ///
    /// - Parameters:
    ///   - lhs: One text.
    ///   - rhs: Another.
    /// - Returns: True when they are the same exact text.
    internal static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.text.unicodeScalars.elementsEqual(rhs.text.unicodeScalars)
    }

    /// Hashes the scalars, so that equal values hash alike.
    ///
    /// - Parameter hasher: The hasher.
    internal func hash(into hasher: inout Hasher) {
        for scalar in text.unicodeScalars {
            hasher.combine(scalar.value)
        }
    }
}
