/// A random number generator seeded from a chunk's name, so that the same chunk always gets the
/// same canaries in the same places (REQ-GEN-2, D-319): SplitMix64 seeded with the name's 64-bit
/// FNV-1a hash.
internal struct ChunkSeed: RandomNumberGenerator {
    /// FNV-1a's offset basis.
    private static let offsetBasis: UInt64 = 0xcbf2_9ce4_8422_2325

    /// FNV-1a's prime.
    private static let prime: UInt64 = 0x0000_0100_0000_01b3

    /// SplitMix64's increment.
    private static let increment: UInt64 = 0x9e37_79b9_7f4a_7c15

    /// SplitMix64's first multiplier.
    private static let firstMultiplier: UInt64 = 0xbf58_476d_1ce4_e5b9

    /// SplitMix64's second multiplier.
    private static let secondMultiplier: UInt64 = 0x94d0_49bb_1331_11eb

    /// SplitMix64's first shift.
    private static let firstShift: UInt64 = 30

    /// SplitMix64's second shift.
    private static let secondShift: UInt64 = 27

    /// SplitMix64's last shift.
    private static let lastShift: UInt64 = 31

    /// The generator's state.
    private var state: UInt64

    /// Seeds a generator from a chunk's name.
    ///
    /// - Parameter name: The chunk's name.
    internal init(name: ChunkName) {
        self.init(text: name.description)
    }

    /// Seeds a generator from any text, such as a category chunk's name (REQ-CAT-6).
    ///
    /// - Parameter text: The text.
    internal init(text: String) {
        var hash = Self.offsetBasis
        for byte in text.utf8 {
            hash = (hash ^ UInt64(byte)) &* Self.prime
        }
        state = hash
    }

    /// The next number.
    ///
    /// - Returns: 64 random bits.
    internal mutating func next() -> UInt64 {
        state &+= Self.increment
        var value = state
        value = (value ^ (value >> Self.firstShift)) &* Self.firstMultiplier
        value = (value ^ (value >> Self.secondShift)) &* Self.secondMultiplier
        return value ^ (value >> Self.lastShift)
    }
}
