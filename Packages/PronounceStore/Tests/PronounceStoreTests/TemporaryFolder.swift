import Foundation
import Testing

/// A folder of its own for each test's files, removed when the test ends (R1-14).
///
/// Put on a suite, it gives each of the suite's tests a new folder in the temporary directory;
/// `SampleDictionary.newURL()` makes its files there.
internal struct TemporaryFolder: SuiteTrait, TestTrait, TestScoping {
    /// The folder of the test that is running, if it has one.
    @TaskLocal internal static var current: URL?

    /// The trait reaches every test of the suite it is put on.
    internal var isRecursive: Bool { true }

    /// Runs a test with a new folder, then removes the folder and everything in it.
    ///
    /// - Parameters:
    ///   - test: The test or suite; a suite gets no folder of its own.
    ///   - testCase: The test's case; nil for a suite.
    ///   - function: The test.
    /// - Throws: An error if the folder cannot be made, or the test's own error.
    internal func provideScope(
        for test: Test,
        testCase: Test.Case?,
        performing function: @concurrent @Sendable () async throws -> Void
    ) async throws {
        guard !test.isSuite, testCase != nil else {
            try await function()
            return
        }
        let manager = FileManager.default
        let folder = manager.temporaryDirectory
            .appendingPathComponent("PronounceStoreTests-\(UUID().uuidString)")
        try manager.createDirectory(at: folder, withIntermediateDirectories: true)
        defer {
            try? manager.removeItem(at: folder)
        }
        try await Self.$current.withValue(folder) {
            try await function()
        }
    }
}

/// The trait as `.temporaryFolder`.
extension Trait where Self == TemporaryFolder {
    /// A folder of its own for each test's files, removed when the test ends.
    internal static var temporaryFolder: Self { Self() }
}
