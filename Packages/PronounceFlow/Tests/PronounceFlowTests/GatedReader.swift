import PronounceKit
import PronounceStore

@testable import PronounceFlow

/// A stand-in reader that holds back the read of one key until the test lets it go, so that a
/// later lookup can end first.
internal actor GatedReader: EntryReading {
    /// The entries for each key.
    private let entriesByKey: [String: [Entry]]

    /// The key whose read waits.
    private let heldKey: String

    /// Lets the held read go on.
    private var gate: CheckedContinuation<Void, Never>?

    /// Wakes a test waiting for the held read to start.
    private var startWaiter: CheckedContinuation<Void, Never>?

    /// Whether the held read has started.
    private var started = false

    /// Makes the reader.
    ///
    /// - Parameters:
    ///   - entriesByKey: The entries for each key.
    ///   - heldKey: The key whose read waits.
    internal init(_ entriesByKey: [String: [Entry]], holding heldKey: String) {
        self.entriesByKey = entriesByKey
        self.heldKey = heldKey
    }

    /// The entries for a key, after the test lets the held key's read go on.
    ///
    /// - Parameter key: The key.
    /// - Returns: The entries.
    internal func entries(forKey key: String) async -> [Entry] {
        if key == heldKey {
            started = true
            startWaiter?.resume()
            startWaiter = nil
            await withCheckedContinuation { continuation in
                gate = continuation
            }
        }
        return entriesByKey[key] ?? []
    }

    /// Waits until the held read has started.
    internal func waitUntilHeld() async {
        guard !started else {
            return
        }
        await withCheckedContinuation { continuation in
            startWaiter = continuation
        }
    }

    /// Lets the held read go on.
    internal func release() {
        gate?.resume()
        gate = nil
    }

    /// No keys: the held lookups are what this reader tests.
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
