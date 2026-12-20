import PronounceKit
import PronounceStore

@testable import PronounceFlow

/// A stand-in reader whose read of one key fails, so that a later step's read fails while the
/// earlier steps' reads succeed (REQ-UI-16, D-366).
internal struct KeyFailingReader: EntryReading {
    /// The entries for each key.
    private let entriesByKey: [String: [Entry]]

    /// The key whose read fails.
    private let failingKey: String

    /// The error that read throws.
    private let error: DictionaryReadError

    /// Makes the reader.
    ///
    /// - Parameters:
    ///   - entriesByKey: The entries for each key.
    ///   - failingKey: The key whose read fails.
    ///   - error: The error that read throws.
    internal init(
        _ entriesByKey: [String: [Entry]], failing failingKey: String, error: DictionaryReadError
    ) {
        self.entriesByKey = entriesByKey
        self.failingKey = failingKey
        self.error = error
    }

    /// The entries for a key, or the error for the failing key.
    ///
    /// - Parameter key: The key.
    /// - Returns: The entries.
    /// - Throws: The reader's error for the failing key.
    internal func entries(forKey key: String) throws(DictionaryReadError) -> [Entry] {
        guard key != failingKey else {
            throw error
        }
        return entriesByKey[key] ?? []
    }

    /// No keys: the failing read is what this reader tests.
    ///
    /// - Returns: None.
    internal func searchKeys(after _: String?, limit _: Int) -> [SearchKeyRow] {
        []
    }

    /// No keys.
    ///
    /// - Returns: None.
    internal func searchKeys(startingWith _: String, limit _: Int) -> [SearchKeyRow] {
        []
    }

    /// No full-text matches.
    ///
    /// - Returns: None.
    internal func fullTextMatches(for _: String, limit _: Int?) -> [Entry] {
        []
    }
}
