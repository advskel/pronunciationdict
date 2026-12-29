/// One line of a direct list's log: what a call was asked, and what it gave (REQ-GEN-12).
internal struct DirectLogLine: Codable, Equatable, Sendable {
    /// The chunk's name.
    internal let chunk: String

    /// The model's ID.
    internal let model: String

    /// The effort.
    internal let effort: String

    /// The version of the instructions.
    internal let instructions: Int

    /// The date.
    internal let date: String

    /// The names asked.
    internal let asked: Int

    /// The names with a sound.
    internal let kept: Int

    /// The lines that the model calls no name.
    internal let noNames: Int

    /// The names without a valid answer after P-GEN-13's tries.
    internal let unanswered: Int

    /// The SHA-256 of the file of answers, by which a file checked once is known.
    internal let sha256: String

    /// The hidden names.
    internal let hidden: Int

    /// The hidden names with a close answer.
    internal let closeHidden: Int

    /// The used share of the week's limit that the chunk's last call told, from 0 to 1; nil in the
    /// lines before December 28, 2026, and when no call told it.
    internal let usedShare: Double?
}
