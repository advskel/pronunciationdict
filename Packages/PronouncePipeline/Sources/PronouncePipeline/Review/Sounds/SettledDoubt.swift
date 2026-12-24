/// A pronunciation that the first reviewer called into doubt, with what became of it (REQ-REV-15).
internal struct SettledDoubt: Sendable {
    /// The pronunciation.
    internal var doubt: SoundDoubt

    /// What became of it.
    internal var fate: SoundFate

    /// The change to make, if any.
    internal var change: ReviewChange?

    /// The second reviewer's answer, if one was asked.
    internal var answer: SoundAnswer?

    /// The same of the same entry among more entries of the spelling.
    ///
    /// - Parameter place: The entry's place among them.
    /// - Returns: The pronunciation, whose change is made at that place.
    internal func moved(to place: Int) -> Self {
        var moved = self
        moved.change = change.map { $0.moved(to: place) }
        return moved
    }
}
