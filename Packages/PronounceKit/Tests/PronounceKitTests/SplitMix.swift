/// A small seeded random number generator, so that a test with random inputs is the same on
/// every run (REQ-DEV-5).
internal struct SplitMix: RandomNumberGenerator {
    /// The added constant of SplitMix64.
    private static let increment: UInt64 = 0x9E37_79B9_7F4A_7C15

    /// The first multiplier.
    private static let firstMultiplier: UInt64 = 0xBF58_476D_1CE4_E5B9

    /// The second multiplier.
    private static let secondMultiplier: UInt64 = 0x94D0_49BB_1331_11EB

    /// The first shift.
    private static let firstShift: UInt64 = 30

    /// The second shift.
    private static let secondShift: UInt64 = 27

    /// The last shift.
    private static let lastShift: UInt64 = 31

    /// The state.
    private var state: UInt64

    /// Makes a generator.
    ///
    /// - Parameter seed: The seed.
    internal init(seed: UInt64) {
        state = seed
    }

    /// The next number.
    ///
    /// - Returns: The number.
    internal mutating func next() -> UInt64 {
        state &+= Self.increment
        var value = state
        value = (value ^ (value >> Self.firstShift)) &* Self.firstMultiplier
        value = (value ^ (value >> Self.secondShift)) &* Self.secondMultiplier
        return value ^ (value >> Self.lastShift)
    }
}
