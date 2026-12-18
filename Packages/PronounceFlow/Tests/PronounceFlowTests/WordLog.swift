import Synchronization

/// The words a stand-in small model was given, in order, safe to read from any task.
internal final class WordLog: Sendable {
    /// The words.
    private let words = Mutex<[String]>([])

    /// The words given so far.
    internal var all: [String] { words.withLock { $0 } }

    /// Records a word.
    ///
    /// - Parameter word: The word.
    internal func append(_ word: String) {
        words.withLock { $0.append(word) }
    }

    /// Lets the stand-in go when the test does.
    deinit {
        // Nothing to release.
    }
}
