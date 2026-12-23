/// What an answer says of a description (REQ-REV-9).
internal enum DescriptionJudgment: String, Codable, Sendable {
    /// A source confirms it.
    case confirmed = "yes"

    /// It is wrong, and the answer gives a right one.
    case corrected = "no"

    /// Nothing the reviewer has settles it.
    case open = "open"
}
