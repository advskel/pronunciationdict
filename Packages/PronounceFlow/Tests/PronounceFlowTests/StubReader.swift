import PronounceKit
import PronounceStore

@testable import PronounceFlow

/// A stand-in for the dictionary's reader, with fixed entries or a fixed error.
internal struct StubReader: EntryReading {
    /// The entries for each key.
    internal let entriesByKey: [String: [Entry]]

    /// The error every read throws, if any.
    internal let error: DictionaryReadError?

    /// Makes a stub.
    ///
    /// - Parameters:
    ///   - entriesByKey: The entries for each key.
    ///   - error: The error every read throws, if any.
    internal init(_ entriesByKey: [String: [Entry]], error: DictionaryReadError?) {
        self.entriesByKey = entriesByKey
        self.error = error
    }

    /// The entries for a key, or the stub's error.
    ///
    /// - Parameter key: The key.
    /// - Returns: The entries.
    /// - Throws: The stub's error, if it has one.
    internal func entries(forKey key: String) throws(DictionaryReadError) -> [Entry] {
        if let error {
            throw error
        }
        return entriesByKey[key] ?? []
    }
}
