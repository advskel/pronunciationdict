/// What gave the entries of the search keys, which says whether a key stands in the key list in
/// memory (REQ-IDX-5).
internal struct KeyOrigin: Sendable {
    /// The search keys whose AI answers were made for the list `headwords` alone (D-446).
    internal let rare: Set<String>

    /// The search keys that a source other than the AI answers gave before the review, which may
    /// have put its own pronunciation in the place of the source's (REQ-REV-15).
    internal let sourced: Set<String>
}
