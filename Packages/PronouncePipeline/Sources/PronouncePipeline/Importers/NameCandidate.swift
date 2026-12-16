/// One candidate for the part of a name that a source pronounces (REQ-IMP-4): a word, a part of
/// a hyphenated word, a particle joined to the word after it, or a surname of several words, with
/// the stretch of the name it covers.
///
/// The name is read as a row of pieces: the parts of each word between its hyphens or dashes, or
/// the word itself when it has none. A candidate covers the pieces from `start` to `end`.
internal struct NameCandidate: Equatable {
    /// The candidate as written, without sentence punctuation at its ends (R2-33).
    internal let text: String

    /// The first piece it covers.
    internal let start: Int

    /// The last piece it covers.
    internal let end: Int

    /// The word, counted between spaces, that its first piece belongs to.
    internal let startWord: Int

    /// The word that its last piece belongs to.
    internal let endWord: Int

    /// Whether it is a particle alone, which is taken only together with the word after it
    /// (D-194).
    internal let isParticle: Bool

    /// Whether it begins with a particle joined to the word after it, which must then be
    /// pronounced too: it fits only when that word cannot begin the pronunciation (D-194).
    internal var joinsParticle = false

    /// How many pieces it covers: a longer candidate beats the shorter ones inside it (D-194,
    /// D-195).
    internal var length: Int {
        end - start + 1
    }
}
