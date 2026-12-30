/// What a model's tokens cost in a batch, in dollars for a million (P-GEN-15).
internal struct BatchPrice: Equatable, Sendable {
    /// The tokens that a price is for.
    private static let million = 1_000_000.0

    /// The price of what the model reads.
    internal let input: Double

    /// The price of what the model writes.
    internal let output: Double

    /// The cost of a call.
    ///
    /// - Parameters:
    ///   - input: The tokens read.
    ///   - output: The tokens written.
    /// - Returns: The cost in dollars.
    internal func cost(input: Double, output: Double) -> Double {
        (input * self.input + output * self.output) / Self.million
    }
}
