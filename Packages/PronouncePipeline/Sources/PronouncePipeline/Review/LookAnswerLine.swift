/// One line a second reviewer writes for the list `looks` (REQ-REV-10).
internal struct LookAnswerLine: ReviewAnswerLine, Hashable {
    /// The JSON names of the fields.
    private enum CodingKeys: String, CodingKey {
        /// `n`.
        case number = "n"

        /// `pick`.
        case pick = "pick"
    }

    /// The line's number.
    internal let number: Int

    /// The number of the better version, or 0 for neither.
    internal let pick: Int

    /// Reads an answer: `12|1`, or the same as a JSON object.
    ///
    /// - Parameter text: The line.
    /// - Returns: The answer, or nil for a line that is none.
    internal static func read(_ text: String) -> Self? {
        guard let short = short(text) else {
            return json(text)
        }
        return Int(short.answer).map { Self(number: short.number, pick: $0) }
    }
}
