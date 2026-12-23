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

    /// The base the digits of a hash are written in.
    private static let hexadecimal = 16

    /// The hexadecimal digits of a 64-bit hash.
    private static let hashDigits = 16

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
        state = Self.hash(of: text)
    }

    /// A text's 64-bit FNV-1a hash, the same in every build, which also names what the review
    /// asked (REQ-REV-5, REQ-REV-10).
    ///
    /// - Parameter text: The text.
    /// - Returns: The hash.
    internal static func hash(of text: String) -> UInt64 {
        var hash = offsetBasis
        for byte in text.utf8 {
            hash = (hash ^ UInt64(byte)) &* prime
        }
        return hash
    }

    /// The first hexadecimal digits of a text's hash.
    ///
    /// - Parameters:
    ///   - text: The text.
    ///   - digits: How many, at most 16.
    /// - Returns: The digits.
    internal static func digits(of text: String, count digits: Int) -> String {
        let written = String(hash(of: text), radix: hexadecimal)
        let padding = String(repeating: "0", count: hashDigits - written.count)
        return String((padding + written).prefix(digits))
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
