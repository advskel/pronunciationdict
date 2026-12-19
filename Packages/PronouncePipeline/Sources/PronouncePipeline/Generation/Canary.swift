/// A hidden canary of a chunk: its line and the `en-US` pronunciations that two or more source
/// families give, which its answer is compared with (REQ-GEN-2, D-319).
internal struct Canary: Hashable, Sendable, Codable {
    /// The line, as it stands among the chunk's lines.
    internal let line: GapLine

    /// The pronunciations an answer may be close to, as the dictionary stores them.
    internal let accepted: [String]
}
