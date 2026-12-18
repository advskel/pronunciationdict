import PronounceFallback

/// A stand-in for the small model that answers from a table, logging the words it is given:
/// no test runs the real model (REQ-DEV-5).
internal final class StubPredictor: WordPredicting {
    /// The answers by word.
    private let answers: [String: String]

    /// Where the words given are logged.
    private let log: WordLog

    /// Makes a model.
    ///
    /// - Parameters:
    ///   - answers: Its answers by word, in Misaki notation.
    ///   - log: Where the words given are logged.
    internal init(_ answers: [String: String], log: WordLog) {
        self.answers = answers
        self.log = log
    }

    /// The table's answer.
    ///
    /// - Parameter word: The word.
    /// - Returns: Its answer, or nil.
    internal func predict(word: String) -> String? {
        log.append(word)
        return answers[word]
    }

    /// Lets the stand-in go when the test does.
    deinit {
        // Nothing to release.
    }
}
