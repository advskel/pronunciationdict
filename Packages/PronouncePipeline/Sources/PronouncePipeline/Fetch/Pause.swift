/// What waits between requests when a server asks for it (D-155); tests use a stub that does not
/// wait (REQ-DEV-5).
internal protocol Pause: Sendable {
    /// Waits.
    ///
    /// - Parameter seconds: How long.
    func wait(seconds: Int) async
}
