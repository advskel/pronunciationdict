/// The sounds that go with one use of a word, as an accepted answer keeps them (REQ-REV-3).
internal struct SenseGroup: Codable, Hashable, Sendable {
    /// The JSON names of the fields.
    private enum CodingKeys: String, CodingKey {
        /// `hint`.
        case hint = "hint"

        /// `as`.
        case parts = "as"

        /// `sounds`.
        case sounds = "sounds"
    }

    /// The sounds, the most common first.
    internal let sounds: [SenseSound]

    /// The codes of the parts of speech, the main one first.
    internal let parts: [String]

    /// The usage that tells the meaning, if any (D-437).
    internal let hint: String?
}
