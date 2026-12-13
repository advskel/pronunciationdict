/// A piece of a General IPA string: fixed text, or an optional part from inside parentheses.
internal struct GeneralIPAPiece: Sendable, Hashable {
    /// The piece's symbols, without its parentheses.
    internal let scalars: [Unicode.Scalar]

    /// Whether the piece was in parentheses, so that a reading may leave it out (REQ-CONV-1).
    internal let isOptional: Bool
}
