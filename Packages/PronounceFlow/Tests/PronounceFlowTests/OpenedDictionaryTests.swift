import Foundation
import PronounceStore
import Testing

@testable import PronounceFlow

/// Tests of opening the dictionary and the problems that stop its use (REQ-DB-3, `06` §4).
@Suite(.timeLimit(.minutes(1)))
internal struct OpenedDictionaryTests {
    /// A new file path in the temporary folder.
    ///
    /// - Returns: The path.
    private static func newURL() -> URL {
        FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    }

    /// The problem an opening gave, or nil when the dictionary opened or the opening was cancelled.
    ///
    /// - Parameter result: The opening's result.
    /// - Returns: The problem.
    private static func problem(_ result: Result<OpenedDictionary, DictionaryProblem>?)
        -> DictionaryProblem?
    {
        guard case .failure(let problem) = result else {
            return nil
        }
        return problem
    }

    @Test
    internal func `REQ-DB-1 the fixture opens with its sources in rank order`() async throws {
        let dictionary = try await FixtureDictionary.opened()
        let ranks = dictionary.sources.map(\.rank)
        #expect(ranks == ranks.sorted())
        #expect(dictionary.sources.first?.name == "Override list")
    }

    @Test
    internal func `REQ-DB-3 no file, a missing file, and a non-dictionary are missing or damaged`()
        async throws
    {
        #expect(Self.problem(await OpenedDictionary.open(url: nil)) == .missingOrDamaged)
        #expect(Self.problem(await OpenedDictionary.open(url: Self.newURL())) == .missingOrDamaged)
        let text = Self.newURL()
        try Data("not a database".utf8).write(to: text)
        #expect(Self.problem(await OpenedDictionary.open(url: text)) == .missingOrDamaged)
    }

    @Test
    internal func `D-130 only a newer schema version is too new`() {
        #expect(DictionaryProblem(.unsupportedSchemaVersion("3")) == .tooNew)
        #expect(DictionaryProblem(.unsupportedSchemaVersion("1")) == .missingOrDamaged)
        #expect(DictionaryProblem(.damaged("row")) == .missingOrDamaged)
        #expect(DictionaryProblem(.database("io")) == .missingOrDamaged)
        #expect(DictionaryProblem(.notADictionary("x")) == .missingOrDamaged)
    }

    @Test
    internal func `REQ-DB-3 a cancelled read is no dictionary problem (R1-10)`() {
        #expect(DictionaryProblem(.cancelled) == nil)
    }
}
