import Testing

@testable import PronounceFallback

/// Tests of the session a warm-up prepares (REQ-FB-11, D-273).
internal struct PreparedSessionTests {
    /// A stand-in for a session.
    private final class Session: Sendable {
        /// Nothing to release.
        deinit {
            // Nothing to release.
        }
    }

    @Test
    internal func `D-273 the prepared session is taken once, by an ask with its instructions`() {
        let prepared = PreparedSession()
        let session = Session()
        prepared.keep(session, instructions: "say it")
        #expect(prepared.take(instructions: "other") == nil)
        #expect(prepared.take(instructions: "say it") === session)
        #expect(prepared.take(instructions: "say it") == nil)
    }

    @Test
    internal func `D-273 a later warm-up replaces the session kept before`() {
        let prepared = PreparedSession()
        let first = Session()
        let second = Session()
        prepared.keep(first, instructions: "say it")
        prepared.keep(second, instructions: "say it")
        #expect(prepared.take(instructions: "say it") === second)
    }
}
