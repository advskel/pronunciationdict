import Synchronization

/// The session a warm-up of Apple's on-phone model prepared, kept until one ask takes it
/// (REQ-FB-11, D-273).
///
/// The session is held as `AnyObject`, since its type needs P-VER-3 and the app runs on iOS 18.
internal final class PreparedSession: Sendable {
    /// The session and the instructions it was made with, if a warm-up left one.
    private let held = Mutex<(session: any AnyObject & Sendable, instructions: String)?>(nil)

    /// Keeps a prepared session, in place of any kept before.
    ///
    /// - Parameters:
    ///   - session: The session.
    ///   - instructions: The instructions it was made with.
    internal func keep(_ session: any AnyObject & Sendable, instructions: String) {
        held.withLock { $0 = (session, instructions) }
    }

    /// Takes the kept session if it was made with these instructions, so no other ask uses it.
    ///
    /// - Parameter instructions: The instructions of the ask.
    /// - Returns: The session, or nil when none was kept with these instructions.
    internal func take(instructions: String) -> (any AnyObject & Sendable)? {
        held.withLock { held in
            guard let kept = held, kept.instructions == instructions else {
                return nil
            }
            held = nil
            return kept.session
        }
    }

    /// Nothing to release.
    deinit {
        // Nothing to release.
    }
}
