/// How many native forms the merge left out, and why, for the report (REQ-MRG-13).
internal struct NativeCounts: Sendable, Hashable {
    /// Those of names whose English entry names no such language (D-475).
    internal var ofOtherOrigin = 0

    /// Those of another name, which a mark of the name's own parts from it (D-521).
    internal var ofOtherName = 0

    /// Those of Wikidata's that two reviewers struck out (REQ-REV-16).
    internal var struckOut = 0

    /// Those of the AI's that a source says otherwise.
    internal var overruled = 0

    /// Those over the limits of a name, and spellings that few bearers use (P-ENT-8, P-ENT-9).
    internal var overLimit = 0

    /// Adds another count.
    ///
    /// - Parameter other: The other count.
    internal mutating func add(_ other: Self) {
        ofOtherOrigin += other.ofOtherOrigin
        ofOtherName += other.ofOtherName
        struckOut += other.struckOut
        overruled += other.overruled
        overLimit += other.overLimit
    }

    /// Adds what settling an entry's forms left out.
    ///
    /// - Parameter forms: The entry's forms.
    internal mutating func add(_ forms: NativeForms) {
        overruled += forms.overruled
        overLimit += forms.overLimit
    }
}
