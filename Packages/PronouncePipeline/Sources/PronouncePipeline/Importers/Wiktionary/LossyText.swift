/// A value that is kept when it is text and dropped otherwise.
internal struct LossyText: Decodable, Sendable {
    /// The text, or nil for any other value.
    internal let text: String?

    /// Decodes text, or nothing.
    ///
    /// - Parameter decoder: The decoder.
    internal init(from decoder: any Decoder) {
        text = try? decoder.singleValueContainer().decode(String.self)
    }
}
