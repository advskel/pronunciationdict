/// A mark of a reference's notation that is no sound.
internal enum ReferenceMark: Hashable, Sendable {
    /// Ends an optional part.
    case closing

    /// A stress that is primary or secondary by the word's place in a phrase.
    case either

    /// Says nothing about the sound.
    case ignored

    /// Opens an optional part.
    case opening

    /// Primary stress.
    case primary

    /// Secondary stress.
    case secondary
}
