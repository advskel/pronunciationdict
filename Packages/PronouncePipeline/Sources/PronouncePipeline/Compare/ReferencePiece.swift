/// One piece of a form in a reference's notation, once its table has read it.
internal enum ReferencePiece: Hashable, Sendable {
    /// A mark.
    case mark(ReferenceMark)

    /// The phonemes of one symbol.
    case phonemes([String])

    /// The space between two words.
    case space
}
