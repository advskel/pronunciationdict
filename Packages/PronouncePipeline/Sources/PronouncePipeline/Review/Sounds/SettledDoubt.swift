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

    /// The two sounds, where both stay.
    internal var pair: SoundPair?

    /// The same of the same entry among more entries of the spelling.
    ///
    /// - Parameter place: The entry's place among them.
    /// - Returns: The pronunciation, whose change is made at that place.
    internal func moved(to place: Int) -> Self {
        var moved = self
        moved.change = change.map { $0.moved(to: place) }
        return moved
    }

    /// The same of a name that only the AI gave before the names from around the world came
    /// (REQ-REV-17, D-514): the sound nearest to the native one takes no other's place, but both
    /// stay, the older one first where Americans bear the name.
    ///
    /// - Parameter isAmerican: Whether a United States name list has the name.
    /// - Returns: The pronunciation with both sounds; itself where the reviewers leave ours alone.
    internal func keepingBoth(isAmerican: Bool) -> Self {
        var both = self
        if case .replacement(_, let ours, let nearest)? = change {
            both.pair = SoundPair(
                ours: ours,
                theirs: nearest,
                isTheirsFirst: !isAmerican,
                spelling: doubt.entry.spelling
            )
        } else if let pair {
            both.pair = SoundPair(
                ours: pair.ours,
                theirs: pair.theirs,
                isTheirsFirst: !isAmerican,
                spelling: pair.spelling
            )
        } else {
            return self
        }
        both.change = nil
        both.fate = .both
        return both
    }
}
