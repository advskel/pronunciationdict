import Testing

/// A string handed to `normalize` and the stored form it must give.
internal struct IPAPair: Sendable, CustomTestStringConvertible {
    /// What a source or reader hands over.
    internal let input: String

    /// The stored form.
    internal let output: String

    /// The pair as the suite prints it.
    internal var testDescription: String { "\(input) → \(output)" }
}
