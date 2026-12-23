/// What an answer says is wrong about a meaning (REQ-REV-6): what is right in its place, or that
/// the spelling does not mean it.
internal struct ReviewFix: Codable, Hashable, Sendable {
    /// The JSON names of the fields.
    private enum CodingKeys: String, CodingKey {
        /// `detail`.
        case detail = "detail"

        /// `gone`.
        case isGone = "gone"

        /// `kind`.
        case kind = "kind"

        /// `m`.
        case meaning = "m"

        /// `series`.
        case series = "series"
    }

    /// The meaning: its number in a subagent's answer, its place in the group's own order in a
    /// saved one.
    ///
    /// The list `say`, whose lines have one meaning, needs none.
    internal var meaning = 1

    /// The code of the right kind, when the kind is wrong.
    internal var kind: String?

    /// The right description, when it is wrong.
    internal var detail: String?

    /// The right series of a `fiction` meaning, when it is wrong.
    internal var series: String?

    /// Whether the spelling does not mean this at all.
    internal var isGone = false

    /// Whether it changes nothing.
    internal var isEmpty: Bool { kind == nil && detail == nil && series == nil && !isGone }

    /// Makes a fix that says nothing yet.
    ///
    /// - Parameter meaning: The meaning.
    internal init(of meaning: Int) {
        self.meaning = meaning
    }

    /// Reads a fix, whose fields may each be missing.
    ///
    /// - Parameter decoder: The decoder.
    /// - Throws: An error for a field of another type.
    internal init(from decoder: any Decoder) throws {
        let fields = try decoder.container(keyedBy: CodingKeys.self)
        meaning = try fields.decodeIfPresent(Int.self, forKey: .meaning) ?? 1
        kind = try fields.decodeIfPresent(String.self, forKey: .kind)
        detail = try fields.decodeIfPresent(String.self, forKey: .detail)
        series = try fields.decodeIfPresent(String.self, forKey: .series)
        isGone = try fields.decodeIfPresent(Bool.self, forKey: .isGone) ?? false
    }

    /// Writes a fix, without the fields that say nothing.
    ///
    /// - Parameter encoder: The encoder.
    /// - Throws: An error of the encoder.
    internal func encode(to encoder: any Encoder) throws {
        var fields = encoder.container(keyedBy: CodingKeys.self)
        try fields.encode(meaning, forKey: .meaning)
        try fields.encodeIfPresent(kind, forKey: .kind)
        try fields.encodeIfPresent(detail, forKey: .detail)
        try fields.encodeIfPresent(series, forKey: .series)
        if isGone {
            try fields.encode(isGone, forKey: .isGone)
        }
    }
}
