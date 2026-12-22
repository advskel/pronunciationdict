import Foundation
import Testing

@testable import PronounceGate

/// Tests of the colored tags on a card (REQ-UI-27, D-430).
extension AppLookRulesTests {
    @Test
    internal func `REQ-UI-27 a tag's text stands out from its fill and from its tint (D-430)`()
        throws
    {
        let data = try Data(
            contentsOf: RepositoryRulesTests.root.appendingPathComponent(Self.accentPath))
        let colors = try Self.colors(in: data)
        // P-UI-4: the tint the view uses.
        let tint = 0.12
        let source = try RepositoryRulesTests.text(of: "App/TagView.swift")
        #expect(source.contains("static let tint = 0.12"))
        for (isDark, text, backgrounds) in [
            (false, [1.0, 1, 1], Self.lightBackgrounds), (true, [0.0, 0, 0], Self.darkBackgrounds),
        ] {
            let accent = try #require(colors[isDark])
            #expect(Self.contrast(text, accent) >= GateConstants.accentContrast)
            for background in backgrounds {
                let tinted = zip(accent, background).map { $0 * tint + $1 * (1 - tint) }
                #expect(Self.contrast(accent, tinted) >= GateConstants.accentContrast)
            }
        }
    }
}
