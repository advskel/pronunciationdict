import Foundation

/// The test fixtures in `Fixtures/`, each cut from its source's real file (`PLAN.md` §3.1).
internal enum Fixture {
    /// The fixtures' folder, found from this file's place.
    internal static let folder = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent()
        .appendingPathComponent("Fixtures")

    /// Reads a fixture.
    ///
    /// - Parameter name: The fixture's file name.
    /// - Returns: Its bytes, or empty data when it is missing, which fails the test reading it.
    internal static func data(_ name: String) -> Data {
        FileManager.default.contents(atPath: folder.appendingPathComponent(name).path) ?? Data()
    }
}
