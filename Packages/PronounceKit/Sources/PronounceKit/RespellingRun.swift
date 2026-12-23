/// Letters of a respelling that stand side by side and are drawn the same way (REQ-RSP-5).
public struct RespellingRun: Sendable, Hashable {
    /// The letters, with any hyphens and spaces among them.
    public let letters: String

    /// Whether the letters have a line under them, as the th of *this* has and the th of *thin*
    /// has not (D-443).
    public let isUnderlined: Bool

    /// Makes a run.
    ///
    /// - Parameters:
    ///   - letters: The letters.
    ///   - isUnderlined: Whether they have a line under them.
    internal init(_ letters: String, isUnderlined: Bool) {
        self.letters = letters
        self.isUnderlined = isUnderlined
    }

    /// Makes a run with no line under it.
    ///
    /// - Parameter letters: The letters.
    internal init(_ letters: String) {
        self.init(letters, isUnderlined: false)
    }

    /// The run with its letters in capitals (REQ-RSP-2).
    ///
    /// - Returns: The run.
    internal func uppercased() -> Self {
        Self(letters.uppercased(), isUnderlined: isUnderlined)
    }
}
