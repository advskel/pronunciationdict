/// One line of `data/categories/log.jsonl`, written when a chunk is accepted (REQ-CAT-6).
internal struct CategoryLogLine: Codable, Hashable, Sendable {
    /// The chunk's name, such as `spellings-1`.
    internal let chunk: String

    /// The model (P-GEN-1).
    internal let model: String

    /// The model's effort (P-GEN-1).
    internal let effort: String

    /// The version of the instructions it was answered with.
    internal let instructions: Int

    /// The UTC date, YYYY-MM-DD.
    internal let date: String

    /// The lines asked, the hidden ones included.
    internal let asked: Int

    /// The answers kept.
    internal let kept: Int

    /// The hidden lines.
    internal let hidden: Int

    /// The hidden lines answered rightly.
    internal let right: Int
}
