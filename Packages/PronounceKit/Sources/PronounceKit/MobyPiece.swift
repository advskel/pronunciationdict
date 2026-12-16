/// One piece of a Moby pronunciation: a sound or a stress mark (`03` §3.5).
internal struct MobyPiece: Sendable, Hashable {
    /// The sound, or nil for a mark.
    internal let sound: KeySound?

    /// The stress mark, or nil for a sound.
    internal let stress: Stress?

    /// Makes a sound.
    ///
    /// - Parameter sound: The sound.
    internal init(sound: KeySound) {
        self.sound = sound
        self.stress = nil
    }

    /// Makes a stress mark.
    ///
    /// - Parameter stress: The mark.
    internal init(stress: Stress) {
        self.sound = nil
        self.stress = stress
    }
}
