/// An accepted answer of the review's list `natives`, one line of `data/review/natives-<n>.jsonl`
/// (REQ-REV-16).
///
/// A name with nothing wrong is saved too, so that it is not asked again.
internal struct NativeAnswer: Codable, Hashable, Sendable {
    /// The name.
    internal let name: String

    /// The spellings asked about.
    internal let forms: [NativeSubject]

    /// The places of those that are no way to write it, from 0.
    internal let wrong: [Int]
}
