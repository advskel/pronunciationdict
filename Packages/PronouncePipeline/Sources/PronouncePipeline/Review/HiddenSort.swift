/// The sorts of hidden lines in the review's lists `order`, `say`, and `looks` (REQ-REV-11).
internal enum HiddenSort: String, Codable, Hashable, Sendable {
    /// The description of something else of the same kind.
    case detail = "detail"

    /// A kind that the meaning surely is not.
    case kind = "kind"

    /// Meanings whose order is certain.
    case order = "order"

    /// A sound that several source families give, which nothing is wrong with.
    case settled = "settled"

    /// Two uses of a word, each with the other's sound.
    case swapped = "sound"
}
