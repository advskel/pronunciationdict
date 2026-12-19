import PronounceFallback
import Testing

/// Tests of the examples the evaluation leaves out (D-297).
internal struct AppleModelExampleTests {
    @Test
    internal func `D-297 the instructions' examples are read from them`() {
        #expect(
            AppleModelPrompt.exampleSpellings == [
                "never", "library", "gnocchi", "Koch", "Saoirse", "Worcester",
            ])
    }
}
