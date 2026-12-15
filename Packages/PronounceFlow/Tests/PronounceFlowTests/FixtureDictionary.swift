import Foundation
import Testing

@testable import PronounceFlow

/// The fixture dictionary, `data/fixtures/dictionary.sqlite` (REQ-DB-9, D-119).
internal enum FixtureDictionary {
    /// The fixture file, found from this file's place in the repository.
    internal static let url = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent()
        .deletingLastPathComponent()
        .deletingLastPathComponent()
        .deletingLastPathComponent()
        .deletingLastPathComponent()
        .appendingPathComponent("data/fixtures/dictionary.sqlite")

    /// Opens the fixture dictionary.
    ///
    /// - Returns: The opened dictionary.
    /// - Throws: `DictionaryProblem` if it cannot be opened, or an error if the opening was
    ///   cancelled.
    internal static func opened() async throws -> OpenedDictionary {
        try #require(await OpenedDictionary.open(url: url)).get()
    }
}
