import Foundation
import PronounceFallback
import Testing

/// Tests that a value of `00-parameters.md` is written once, in the package whose rule it is
/// (REQ-ARCH-6, D-276).
internal struct FlowConstantsTests {
    /// The package's source files, found from this file's place in the repository.
    private static let sourcesURL = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent()
        .deletingLastPathComponent()
        .deletingLastPathComponent()
        .appendingPathComponent("Sources/PronounceFlow")

    /// The package's constants file.
    private static let constantsFile = "FlowConstants.swift"

    @Test
    internal func `REQ-ARCH-6 the constants of this package repeat no value of another's`() throws {
        let constants = try String(
            contentsOf: Self.sourcesURL.appendingPathComponent(Self.constantsFile),
            encoding: .utf8)
        // R3-19: P-FB-1 is PronounceFallback's, read as `Fallback.longestQuery`; P-WF-2 is
        // PronounceKit's, which splits the compounds itself (D-278).
        for name in ["longestQuery", "shortestCompoundPart"] {
            #expect(!constants.contains(name), "FlowConstants repeats \(name)")
        }
        #expect(Fallback.longestQuery == 64)
        let files = try FileManager.default.contentsOfDirectory(atPath: Self.sourcesURL.path)
            .filter { $0.hasSuffix(".swift") }
        let users = try files.filter { file in
            try String(contentsOf: Self.sourcesURL.appendingPathComponent(file), encoding: .utf8)
                .contains("Fallback.longestQuery")
        }
        #expect(users == ["SearchModel.swift"])
    }
}
