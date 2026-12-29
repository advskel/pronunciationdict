import Testing

/// Tests of how a card's native line is read by VoiceOver, from the view's own file
/// (REQ-A11Y-1, D-472, R8-38).
extension AppLookRulesTests {
    @Test
    internal func `REQ-A11Y-1 the native line's elements are identified by place, not by text`()
        throws
    {
        // Two forms can have one sound ("IPA, a̠be̞" twice for 安倍 and 安部), and equal texts as
        // identities repeat a ForEach's identity, which SwiftUI leaves undefined.
        let source = try RepositoryRulesTests.text(of: "App/NativeLineView.swift")
        #expect(source.contains("id: \\.offset"))
        #expect(!source.contains("id: \\.self"))
    }
}
