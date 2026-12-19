/// One line of `data/generated/log.jsonl`, written when a chunk is accepted (REQ-GEN-5, D-323).
internal struct GeneratedLogLine: Codable, Equatable, Sendable {
    /// The log's field names.
    private enum CodingKeys: String, CodingKey {
        /// The lines asked, canaries included.
        case asked = "asked"
        /// The canaries asked.
        case canaries = "canaries"
        /// The chunk's name.
        case chunk = "chunk"
        /// The canaries answered close.
        case closeCanaries = "close_canaries"
        /// The UTC date.
        case date = "date"
        /// The lines dropped, canaries left out.
        case dropped = "dropped"
        /// The model's effort.
        case effort = "effort"
        /// The instructions' version.
        case instructions = "instructions"
        /// The records kept.
        case kept = "kept"
        /// The model.
        case model = "model"
    }

    /// The chunk's name, such as `places-1`.
    internal let chunk: String

    /// The model (P-GEN-1).
    internal let model: String

    /// The model's effort (P-GEN-1).
    internal let effort: String

    /// The version of `INSTRUCTIONS.md` the chunk was answered with.
    internal let instructions: Int

    /// The UTC date, YYYY-MM-DD.
    internal let date: String

    /// The lines asked, canaries included.
    internal let asked: Int

    /// The records kept.
    internal let kept: Int

    /// The lines dropped, canaries left out.
    internal let dropped: Int

    /// The canaries asked.
    internal let canaries: Int

    /// The canaries answered close (D-319).
    internal let closeCanaries: Int
}
