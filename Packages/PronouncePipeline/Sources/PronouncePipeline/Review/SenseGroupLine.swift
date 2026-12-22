/// The sounds that go with one use of a word, as a subagent writes them (REQ-REV-3).
internal struct SenseGroupLine: Decodable, Hashable, Sendable {
    /// The JSON names of the fields.
    private enum CodingKeys: String, CodingKey {
        /// `hint`.
        case hint = "hint"

        /// `as`.
        case parts = "as"

        /// `sounds`.
        case sounds = "sounds"
    }

    /// The numbers of the sounds, the most common first.
    internal let sounds: [Int]

    /// The codes of the parts of speech, the main one first.
    internal let parts: [String]

    /// One of the line's own usages, if any.
    internal let hint: String?
}
