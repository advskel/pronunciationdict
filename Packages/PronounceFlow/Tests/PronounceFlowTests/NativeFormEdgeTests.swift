import PronounceKit
import Testing

@testable import PronounceFlow

/// Tests of the edges of the native forms on a card (REQ-UI-11, R8-24).
internal struct NativeFormEdgeTests {
    @Test
    internal func `REQ-UI-11 a native form with its sound is listed once`() throws {
        let form = try Pronunciation(
            ipa: "ta̠ka̠ha̠ɕi",
            language: try #require(LanguageTag("ja")),
            label: .original,
            sources: [.wikipedia],
            confidence: 0.9,
            written: NativeSpelling("高橋")
        )
        #expect(NativeForm.forms(of: [form, form], besides: "Takahashi").count == 1)
    }
}
